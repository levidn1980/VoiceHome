import SwiftUI
import UIKit
import GoogleMobileAds
import UserMessagingPlatform
import AppTrackingTransparency

/// AdMob IDs. Test IDs from Google are used until the real ones are filled in.
/// Never tap your own live ads: AdMob can suspend the account.
enum AdConfig {
    // Real IDs from admob.google.com (Apps → Home Helper → Ad units). Leave empty to use test ads.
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

    /// A new session (with its app open ad) starts at launch, or when the app comes back
    /// after this long in the background.
    static let sessionGap: TimeInterval = 5 * 60
    /// An interstitial is due this long after the last full-screen ad (or the session start).
    static let interstitialEvery: TimeInterval = 90
    /// After a command, wait this long so the smart speaker can answer before any ad.
    static let speakerAnswerTime: TimeInterval = 6
    /// Shortest time between the end of one full-screen ad and the next.
    static let minGapAfterFullScreen: TimeInterval = 5
}

/// Ad rules:
/// - First launch: an app open ad right after the welcome guide (and the consent questions).
/// - Every later session: an app open ad when the app opens.
/// - Interstitial: due every 90 seconds after the last full-screen ad. It waits for a safe moment:
///   never while the iPhone is speaking or the speaker is answering, never while the keyboard is up
///   or another screen (editor, settings sheet) is open.
/// - A banner at the bottom of every tab (Remote, Routines, Rooms, Settings) and every screen opened
///   inside them. One banner per screen, never next to buttons that could be tapped by mistake.
/// - No ads in Family mode.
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
    private var lastSpeechEndedAt: Date?
    private var keyboardVisible = false
    private var ticker: Task<Void, Never>?

    /// First launch ever only: the first interstitial comes at the user's first action
    /// (a command, a routine or a tab change) instead of after 90 seconds.
    /// It never follows the app open ad directly: AdMob does not allow interstitials on app load.
    private var firstVisitBreakArmed = false
    private var userActedSinceArmed = false

    /// Automatic screenshots and the first-launch guide run without ads.
    private var disabledForScreenshots: Bool { UserDefaults.standard.bool(forKey: "skipOnboarding") }

    private var launchCount: Int {
        get { UserDefaults.standard.integer(forKey: "ads.launchCount") }
        set { UserDefaults.standard.set(newValue, forKey: "ads.launchCount") }
    }

    private func adsAllowed(_ model: AppModel) -> Bool {
        !disabledForScreenshots && model.settings.onboardingDone && !model.settings.familyMode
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

        watchKeyboard()
        await loadInterstitial()
        beginSession(model: model, coldStart: true)
        startTicker()
    }

    private func watchKeyboard() {
        let center = NotificationCenter.default
        center.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.keyboardVisible = true }
        }
        center.addObserver(forName: UIResponder.keyboardWillHideNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.keyboardVisible = false }
        }
    }

    /// Checks every few seconds whether an interstitial is due and the moment is safe.
    private func startTicker() {
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                await self?.tick()
            }
        }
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
        firstVisitBreakArmed = coldStart && launchCount == 1
        userActedSinceArmed = false
        // Count the interstitial timer from the start of this session.
        lastFullScreenAt = nil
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
            let timeout = Task { try? await Task.sleep(for: .seconds(6)); loading.cancel() }
            await loading.value
            timeout.cancel()
            // Too late: the user is already using the app, so skip it this time.
            guard let start = sessionStartedAt, Date().timeIntervalSince(start) < 8 else { return }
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
        lastSpeechEndedAt = Date()
    }

    /// The iPhone started speaking a command or routine: counts as the user's first action.
    func speakingStarted() { userAction() }

    /// Call on a natural break chosen by the user, such as switching tabs.
    func userAction() {
        guard firstVisitBreakArmed else { return }
        userActedSinceArmed = true
        Task { await tick() }
    }

    /// True when an ad would not interrupt anything.
    private var isSafeMoment: Bool {
        guard UIApplication.shared.applicationState == .active,
              !isShowingFullScreen,
              !keyboardVisible,
              !SpeechService.shared.isSpeaking else { return false }
        if let ended = lastSpeechEndedAt, Date().timeIntervalSince(ended) < AdConfig.speakerAnswerTime { return false }
        // Another screen (editor, consent form) is open on top: wait.
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        if scene?.keyWindow?.rootViewController?.presentedViewController != nil { return false }
        return true
    }

    private func tick() async {
        let model = AppModel.shared
        guard canShowAds, adsAllowed(model), let start = sessionStartedAt else { return }
        let since = lastFullScreenAt ?? start
        let firstBreak = firstVisitBreakArmed && userActedSinceArmed
        // Never straight after another full-screen ad, even for the first-visit break.
        let wait = firstBreak ? AdConfig.minGapAfterFullScreen : AdConfig.interstitialEvery
        guard Date().timeIntervalSince(since) >= wait else { return }
        if let t = interstitialLoadedAt, Date().timeIntervalSince(t) > 3600 { interstitial = nil }
        if interstitial == nil { await loadInterstitial(); return }
        guard isSafeMoment, let ad = interstitial else { return }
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
            firstVisitBreakArmed = false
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
    @State private var loaded = false

    var body: some View {
        if ads.canShowAds && !model.settings.familyMode {
            let size = largeAnchoredAdaptiveBanner(width: UIScreen.main.bounds.width)
            BannerContainer(adSize: size, loaded: $loaded)
                .frame(width: size.size.width, height: size.size.height)
                .frame(maxWidth: .infinity)
                .frame(height: loaded ? size.size.height : 1)
                .opacity(loaded ? 1 : 0)
                .clipped()
                .background(loaded ? AnyShapeStyle(.bar) : AnyShapeStyle(.clear))
                .animation(.easeOut(duration: 0.2), value: loaded)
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
