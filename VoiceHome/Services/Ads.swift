import SwiftUI
import UIKit
import GoogleMobileAds
import UserMessagingPlatform
import AppTrackingTransparency

/// AdMob IDs. Test IDs from Google are used until the real ones are filled in.
/// Never tap your own live ads: AdMob can suspend the account.
enum AdConfig {
    // Real IDs from admob.google.com (Apps → Voice Home → Ad units). Leave empty to use test ads.
    static let realAppOpen = "ca-app-pub-3986633967125744/7003717887"
    static let realInterstitial = "ca-app-pub-3986633967125744/7543928880"
    static let realBanner = "ca-app-pub-3986633967125744/2685198924"

    private static let testAppOpen = "ca-app-pub-3940256099942544/5575463023"
    private static let testInterstitial = "ca-app-pub-3940256099942544/4411468910"
    private static let testBanner = "ca-app-pub-3940256099942544/2435281174"

    #if DEBUG
    static let appOpen = testAppOpen
    static let interstitial = testInterstitial
    static let banner = testBanner
    #else
    static let appOpen = realAppOpen.isEmpty ? testAppOpen : realAppOpen
    static let interstitial = realInterstitial.isEmpty ? testInterstitial : realInterstitial
    static let banner = realBanner.isEmpty ? testBanner : realBanner
    #endif

    /// A new session starts at launch, or when the app comes back after this long in the background.
    static let sessionGap: TimeInterval = 30 * 60
    /// Minimum time between two full-screen ads.
    static let fullScreenGap: TimeInterval = 90
    /// Commands the user must have run in a session before the interstitial may show.
    static let actionsBeforeInterstitial = 2
}

/// Ad rules, per session:
/// - 1 app open ad when a session starts (not on the very first launch, not in Family mode).
/// - 1 interstitial at a natural break: a few seconds after a command or routine has finished
///   and the speaker has had time to answer, never while the iPhone is speaking.
/// - A banner at the bottom of the Remote, Routines and Rooms tabs.
@MainActor
final class AdsManager: NSObject, ObservableObject {
    static let shared = AdsManager()

    /// True once consent is settled and the SDK has started. Banners appear only then.
    @Published private(set) var canShowAds = false

    private var started = false
    private var appOpenAd: AppOpenAd?
    private var appOpenLoadedAt: Date?
    private var interstitial: InterstitialAd?
    private var interstitialLoadedAt: Date?
    private var isShowingFullScreen = false
    private var lastFullScreenAt: Date?

    private var sessionStartedAt: Date?
    private var backgroundedAt: Date?
    private var appOpenShownThisSession = false
    private var interstitialShownThisSession = false
    private var actionsThisSession = 0
    private var pendingInterstitial: Task<Void, Never>?

    /// Automatic screenshots and the first-launch guide run without ads.
    private var disabledForScreenshots: Bool { UserDefaults.standard.bool(forKey: "skipOnboarding") }

    private var launchCount: Int {
        get { UserDefaults.standard.integer(forKey: "ads.launchCount") }
        set { UserDefaults.standard.set(newValue, forKey: "ads.launchCount") }
    }

    private func adsAllowed(_ model: AppModel) -> Bool {
        !disabledForScreenshots && model.settings.onboardingDone && !model.settings.familyMode
            && !Store.shared.isPremium
    }

    // MARK: Start-up

    /// Call when the app is active and the guide has been closed.
    func startIfNeeded(model: AppModel) async {
        guard !started, adsAllowed(model) else { return }
        started = true
        launchCount += 1

        // 1. Ask for consent where the law requires it (EEA, UK, Switzerland and some US states).
        await updateConsent()
        // 2. Ask iOS for permission to use the advertising identifier.
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            try? await Task.sleep(for: .seconds(1))
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }
        guard ConsentInformation.shared.canRequestAds else { return }

        // Keep ad sound off so it can never be heard by, or talk over, the smart speaker.
        MobileAds.shared.isApplicationMuted = true
        // The app is rated 4+, so ask only for ads suitable for everyone.
        MobileAds.shared.requestConfiguration.maxAdContentRating = .general
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            MobileAds.shared.start { _ in done.resume() }
        }
        canShowAds = true

        await loadInterstitial()
        beginSession(model: model, coldStart: true)
    }

    private func updateConsent() async {
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters()) { _ in
                done.resume()
            }
        }
        try? await ConsentForm.loadAndPresentIfRequired(from: Self.topViewController())
    }

    var privacyOptionsRequired: Bool {
        ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    func showPrivacyOptions() async {
        try? await ConsentForm.presentPrivacyOptionsForm(from: Self.topViewController())
    }

    // MARK: Sessions

    func scenePhaseChanged(_ phase: ScenePhase, model: AppModel) {
        switch phase {
        case .background:
            backgroundedAt = Date()
        case .active:
            guard started, let away = backgroundedAt else { return }
            backgroundedAt = nil
            if Date().timeIntervalSince(away) >= AdConfig.sessionGap {
                beginSession(model: model, coldStart: false)
            }
        default:
            break
        }
    }

    private func beginSession(model: AppModel, coldStart: Bool) {
        sessionStartedAt = Date()
        appOpenShownThisSession = false
        interstitialShownThisSession = false
        actionsThisSession = 0
        // Google recommends no app open ad on the very first launch.
        guard launchCount > 1 || !coldStart else {
            Task { await loadAppOpen() }
            return
        }
        Task { await showAppOpen(model: model) }
    }

    // MARK: App open ad

    private func loadAppOpen() async {
        guard canShowAds else { return }
        do {
            let ad = try await AppOpenAd.load(with: AdConfig.appOpen, request: Request())
            ad.fullScreenContentDelegate = self
            appOpenAd = ad
            appOpenLoadedAt = Date()
        } catch {
            appOpenAd = nil
        }
    }

    private var appOpenReady: Bool {
        guard appOpenAd != nil, let t = appOpenLoadedAt else { return false }
        return Date().timeIntervalSince(t) < 4 * 3600
    }

    private func showAppOpen(model: AppModel) async {
        guard canShowAds, !appOpenShownThisSession, adsAllowed(model) else { return }
        if !appOpenReady {
            // Wait a few seconds at most; a late ad would interrupt the user.
            let loading = Task { await loadAppOpen() }
            let timeout = Task { try? await Task.sleep(for: .seconds(4)); loading.cancel() }
            await loading.value
            timeout.cancel()
            guard let start = sessionStartedAt, Date().timeIntervalSince(start) < 6 else { return }
        }
        guard appOpenReady, let ad = appOpenAd, !isShowingFullScreen,
              !SpeechService.shared.isSpeaking, adsAllowed(model) else { return }
        appOpenShownThisSession = true
        isShowingFullScreen = true
        ad.present(from: Self.topViewController())
    }

    // MARK: Interstitial

    private func loadInterstitial() async {
        guard canShowAds else { return }
        do {
            let ad = try await InterstitialAd.load(with: AdConfig.interstitial, request: Request())
            ad.fullScreenContentDelegate = self
            interstitial = ad
            interstitialLoadedAt = Date()
        } catch {
            interstitial = nil
        }
    }

    /// Call when the iPhone has finished speaking a command or a whole routine.
    func speakingFinished(model: AppModel) {
        guard canShowAds, adsAllowed(model) else { return }
        actionsThisSession += 1
        guard !interstitialShownThisSession, actionsThisSession >= AdConfig.actionsBeforeInterstitial else { return }
        pendingInterstitial?.cancel()
        pendingInterstitial = Task { [weak self] in
            // Give the smart speaker time to answer first.
            try? await Task.sleep(for: .seconds(6))
            guard !Task.isCancelled else { return }
            await self?.showInterstitial(model: model)
        }
    }

    /// Call when the user starts speaking again, so a waiting interstitial does not interrupt.
    func speakingStarted() {
        pendingInterstitial?.cancel()
        pendingInterstitial = nil
    }

    private func showInterstitial(model: AppModel) async {
        if let t = interstitialLoadedAt, Date().timeIntervalSince(t) > 3600 { interstitial = nil }
        if interstitial == nil { await loadInterstitial(); return }
        if let last = lastFullScreenAt, Date().timeIntervalSince(last) < AdConfig.fullScreenGap { return }
        guard let ad = interstitial, !isShowingFullScreen, !SpeechService.shared.isSpeaking,
              adsAllowed(model), UIApplication.shared.applicationState == .active else { return }
        interstitialShownThisSession = true
        isShowingFullScreen = true
        ad.present(from: Self.topViewController())
    }

    // MARK: Helpers

    static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        var top = scene?.keyWindow?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}

extension AdsManager: FullScreenContentDelegate {
    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor in self.fullScreenEnded(ad) }
    }

    nonisolated func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        Task { @MainActor in self.fullScreenEnded(ad) }
    }

    private func fullScreenEnded(_ ad: FullScreenPresentingAd) {
        isShowingFullScreen = false
        lastFullScreenAt = Date()
        if ad is AppOpenAd {
            appOpenAd = nil
            Task { await loadAppOpen() }
        } else {
            interstitial = nil
            Task { await loadInterstitial() }
        }
    }
}

// MARK: Banner

/// Anchored adaptive banner. Takes no space until an ad has actually arrived,
/// so users never see an empty strip when AdMob has no ad to show.
struct BannerAdView: View {
    @EnvironmentObject private var model: AppModel
    @ObservedObject private var ads = AdsManager.shared
    @ObservedObject private var store = Store.shared
    @State private var loaded = false
    @State private var showPaywall = false

    var body: some View {
        if ads.canShowAds && !model.settings.familyMode && !store.isPremium {
            let size = largeAnchoredAdaptiveBanner(width: UIScreen.main.bounds.width)
            BannerContainer(adSize: size, loaded: $loaded)
                .frame(width: size.size.width, height: size.size.height)
                .frame(maxWidth: .infinity)
                .frame(height: loaded ? size.size.height : 1)
                .opacity(loaded ? 1 : 0)
                .clipped()
                .background(loaded ? AnyShapeStyle(.bar) : AnyShapeStyle(.clear))
                .overlay(alignment: .topTrailing) {
                    if loaded {
                        Button { showPaywall = true } label: {
                            Label("Remove ads", systemImage: "xmark")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(.regularMaterial, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .offset(y: -26)
                        .padding(.trailing, 8)
                    }
                }
                .animation(.easeOut(duration: 0.2), value: loaded)
                .sheet(isPresented: $showPaywall) {
                    PaywallView().environmentObject(store)
                }
        }
    }
}

private struct BannerContainer: UIViewRepresentable {
    let adSize: AdSize
    @Binding var loaded: Bool

    func makeCoordinator() -> Coordinator { Coordinator(loaded: $loaded) }

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: adSize)
        banner.adUnitID = AdConfig.banner
        banner.rootViewController = AdsManager.topViewController()
        banner.delegate = context.coordinator
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}

    final class Coordinator: NSObject, BannerViewDelegate {
        private var loaded: Binding<Bool>
        init(loaded: Binding<Bool>) { self.loaded = loaded }

        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            DispatchQueue.main.async { self.loaded.wrappedValue = true }
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            DispatchQueue.main.async { self.loaded.wrappedValue = false }
            // No ad right now (common for new apps). Try again in a minute.
            DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak bannerView] in
                guard let bannerView, bannerView.window != nil else { return }
                bannerView.load(Request())
            }
        }
    }
}
