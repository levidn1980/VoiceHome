import SwiftUI

@main
struct VoiceHomeApp: App {
    @StateObject private var model = AppModel.shared
    @StateObject private var speech = SpeechService.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(speech)
                .tint(Color.brand)
                .onAppear {
                    let appModel = model
                    speech.onSpoke = { [weak appModel] text, routineID in
                        appModel?.record(text, routineID: routineID)
                    }
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var speech: SpeechService
    @Environment(\.scenePhase) private var scenePhase
    private let ads = AdsManager.shared

    // Launch argument "-startTab N" opens a given tab (used for automatic screenshots).
    @State private var selectedTab = UserDefaults.standard.integer(forKey: "startTab")
    // Launch argument "-screenshotScene NAME" prepares a screen for automatic App Store screenshots.
    @State private var scene = UserDefaults.standard.string(forKey: "screenshotScene") ?? ""
    @State private var showScene = false

    var body: some View {
        Group {
            if model.settings.familyMode {
                FamilyRemoteView()
            } else {
                tabs
            }
        }
        .dynamicTypeSize(typeSizes)
        .safeAreaInset(edge: .top, spacing: 0) {
            if speech.isSpeaking {
                SpeakingBar()
            } else if let routine = speech.lastCombinedRoutine {
                CombinedFallbackBar(routine: routine)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: speech.isSpeaking)
        .fullScreenCover(isPresented: Binding(
            get: { !model.settings.onboardingDone },
            set: { shown in if !shown { model.settings.onboardingDone = true } }
        )) {
            OnboardingView()
        }
        // Links from the widget: voicehome://speak?text=…  and  voicehome://routine?id=…
        .onOpenURL(perform: handle)
        .task { await prepareScreenshotScene() }
        // Ads start once the welcome guide is closed (see Services/Ads.swift for the rules).
        .task(id: model.settings.onboardingDone) { await ads.startIfNeeded(model: model) }
        .onChange(of: scenePhase) { _, phase in ads.scenePhaseChanged(phase, model: model) }
        .onChange(of: speech.isSpeaking) { _, speaking in
            if speaking { ads.speakingStarted() } else { ads.speakingFinished(model: model) }
        }
    }

    private var sampleRoutine: Routine? {
        model.routines.first(where: { $0.name == "Good Night" }) ?? model.routines.first
    }

    @ViewBuilder
    private var sceneView: some View {
        switch scene {
        case "editor":
            if let routine = sampleRoutine {
                NavigationStack { RoutineEditorView(original: routine) }
            }
        case "voicelab":
            NavigationStack { VoiceLabView() }
        case "setup":
            if let device = SetupGuides.devices.first {
                NavigationStack {
                    SetupWizardView(title: device.name, steps: device.steps,
                                    color: Palette.color(at: 0), device: device, startPage: 3)
                }
            }
        default:
            EmptyView()
        }
    }

    private func prepareScreenshotScene() async {
        switch scene {
        case "family":
            model.settings.familyMode = true
        case "editor", "voicelab", "setup":
            showScene = true
        case "running":
            if let routine = sampleRoutine {
                speech.showDemoProgress(routine)
            }
        default:
            break
        }
    }

    private var tabs: some View {
        tabView
            .fullScreenCover(isPresented: $showScene) {
                sceneView
                    .environmentObject(model)
                    .environmentObject(speech)
                    .tint(Color.brand)
            }
    }

    /// Each tab has its own colour from the icon: Remote blue, Routines orange, Rooms green, Settings pink.
    private var tabColor: Color {
        [Palette.blue, Palette.orange, Palette.green, Palette.pink][min(max(selectedTab, 0), 3)]
    }

    private var tabView: some View {
        TabView(selection: $selectedTab) {
            NavigationStack { RemoteView(selectedTab: $selectedTab) }
                .safeAreaInset(edge: .bottom, spacing: 0) { BannerAdView() }
                .tabItem { Label("Remote", systemImage: "dot.radiowaves.left.and.right") }
                .tag(0)

            NavigationStack { RoutinesView() }
                .safeAreaInset(edge: .bottom, spacing: 0) { BannerAdView() }
                .tabItem { Label("Routines", systemImage: "play.square.stack") }
                .tag(1)

            NavigationStack { RoomsView() }
                .safeAreaInset(edge: .bottom, spacing: 0) { BannerAdView() }
                .tabItem { Label("Rooms", systemImage: "door.left.hand.closed") }
                .tag(2)

            NavigationStack { SettingsView() }
                .safeAreaInset(edge: .bottom, spacing: 0) { BannerAdView() }
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(3)
        }
        .tint(tabColor)
        .onChange(of: selectedTab) { _, _ in ads.userAction() }   // a tab change is a natural break
    }

    private var typeSizes: ClosedRange<DynamicTypeSize> {
        model.settings.largeText || model.settings.familyMode
            ? DynamicTypeSize.xxLarge...DynamicTypeSize.accessibility3
            : DynamicTypeSize.xSmall...DynamicTypeSize.accessibility5
    }

    private func handle(_ url: URL) {
        guard url.scheme == "voicehome" else { return }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> String? { items.first(where: { $0.name == name })?.value }

        switch url.host {
        case "speak":
            if let text = value("text") {
                if !model.settings.familyMode { selectedTab = 0 }
                speech.speak(text, settings: model.settings)
            }
        case "routine":
            if let id = value("id").flatMap(UUID.init(uuidString:)), let routine = model.routine(id) {
                if !model.settings.familyMode { selectedTab = 1 }
                speech.run(routine, settings: model.settings)
            }
        default:
            break
        }
    }
}
