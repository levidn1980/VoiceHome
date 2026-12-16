import AVFoundation
import ActivityKit
import Combine

/// Speaks commands out loud through the iPhone speaker, so a nearby smart speaker
/// hears "<wake word>… <command>". Routines are spoken one step at a time:
/// after each command it either waits a fixed time or, with Smart wait,
/// listens until the speaker has finished answering.
@MainActor
final class SpeechService: NSObject, ObservableObject {
    static let shared = SpeechService()

    @Published private(set) var isSpeaking = false
    @Published private(set) var isListening = false
    @Published private(set) var currentText: String?
    @Published private(set) var routineName: String?
    @Published private(set) var step = 0
    @Published private(set) var total = 0
    /// The routine that just finished as one sentence, offered "Run step by step" as a fallback.
    @Published var lastCombinedRoutine: Routine?

    /// Called once for every single command or routine that starts, to keep history.
    var onSpoke: (@MainActor (String, UUID?) -> Void)?

    private let synthesizer = AVSpeechSynthesizer()
    private let monitor = AudioLevelMonitor()
    private var queue: [String] = []
    private var settings = AppSettings()
    private var gap: Double = 0
    private var includeWake = true
    private var runID = 0
    private var commandUtterance: ObjectIdentifier?
    private var waitTask: Task<Void, Never>?
    private var activity: Activity<RoutineActivityAttributes>?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    // MARK: - Public

    func speak(_ text: String, settings: AppSettings) {
        let command = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !command.isEmpty else { return }
        lastCombinedRoutine = nil
        start([command], settings: settings, gap: 0, routine: nil)
        onSpoke?(command, nil)
    }

    /// Runs a routine. With Gemini and "one sentence" on, all steps are joined into one request.
    func run(_ routine: Routine, settings: AppSettings, stepByStep: Bool = false) {
        let steps = routine.steps
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !steps.isEmpty else { return }
        let combine = !stepByStep && routine.oneSentence && settings.assistant.understandsOneSentence && steps.count > 1
        lastCombinedRoutine = combine ? routine : nil
        start(combine ? [routine.combinedSentence] : steps, settings: settings, gap: routine.gap, routine: routine)
        onSpoke?(routine.name, routine.id)
    }

    /// Voice Lab preview: no wake word, not saved to history.
    func preview(_ text: String, settings: AppSettings) {
        start([text], settings: settings, gap: 0, routine: nil, includeWake: false)
    }

    func stop() {
        runID += 1
        synthesizer.stopSpeaking(at: .immediate)
        waitTask?.cancel()
        monitor.stop()
        reset()
    }

    static var micPermissionGranted: Bool {
        AVAudioApplication.shared.recordPermission == .granted
    }

    static func requestMicPermission() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }

    /// Voices installed for a language, best quality first.
    static func voices(for language: String) -> [AVSpeechSynthesisVoice] {
        let prefix = String(language.prefix(2))
        return AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language == language || $0.language.hasPrefix(prefix) }
            .sorted { a, b in
                a.quality.rawValue == b.quality.rawValue ? a.name < b.name : a.quality.rawValue > b.quality.rawValue
            }
    }

    // MARK: - Running

    private func start(_ commands: [String], settings: AppSettings, gap: Double, routine: Routine?, includeWake: Bool = true) {
        runID += 1
        synthesizer.stopSpeaking(at: .immediate)
        waitTask?.cancel()
        monitor.stop()
        endActivity()

        self.settings = settings
        self.gap = gap
        self.includeWake = includeWake
        queue = commands
        total = commands.count
        step = 0
        routineName = routine?.name
        isSpeaking = true
        configureAudioSession(listening: settings.smartWait && routine != nil && commands.count > 1)

        if let routine {
            startActivity(routine)
        }
        speakStep(0, run: runID)
    }

    private func speakStep(_ index: Int, run: Int) {
        guard run == runID else { return }
        guard index < queue.count else { finish(); return }
        step = index + 1
        currentText = queue[index]
        isListening = false
        updateActivity()

        let voice = settings.voiceIdentifier.flatMap { AVSpeechSynthesisVoice(identifier: $0) }
            ?? AVSpeechSynthesisVoice(language: settings.voiceLanguage)
            ?? AVSpeechSynthesisVoice(language: "en-US")

        func utterance(_ text: String) -> AVSpeechUtterance {
            let u = AVSpeechUtterance(string: text)
            u.voice = voice
            u.rate = Float(settings.rate)
            u.pitchMultiplier = Float(settings.pitch)
            u.volume = Float(settings.volume)
            return u
        }

        let wake = settings.wakeWord.trimmingCharacters(in: .whitespaces)
        if includeWake && !wake.isEmpty {
            let w = utterance(wake)
            w.postUtteranceDelay = settings.wakePause   // let the speaker start listening
            synthesizer.speak(w)
        }
        let c = utterance(queue[index])
        commandUtterance = ObjectIdentifier(c)
        synthesizer.speak(c)
    }

    private func commandFinished(run: Int) {
        guard run == runID else { return }
        let index = step - 1
        if index >= queue.count - 1 { finish(); return }

        if settings.smartWait && Self.micPermissionGranted {
            waitForAnswer(thenSpeak: index + 1, run: run)
        } else {
            let seconds = gap
            waitTask = Task { [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                guard !Task.isCancelled else { return }
                self?.speakStep(index + 1, run: run)
            }
        }
    }

    /// Smart wait: listen until the speaker starts answering and then goes quiet.
    private func waitForAnswer(thenSpeak next: Int, run: Int) {
        isListening = true
        updateActivity()
        do { try monitor.start() } catch {
            isListening = false
            speakStep(next, run: run)
            return
        }
        waitTask = Task { [weak self] in
            guard let self else { return }
            let started = Date()
            var samples: [Float] = []
            var heard = false
            var lastLoud = Date()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                let now = Date()
                let elapsed = now.timeIntervalSince(started)
                let level = self.monitor.level
                // First half second: learn how loud the room is.
                if elapsed < 0.5 { samples.append(level); continue }
                let ambient = samples.isEmpty ? -60 : samples.reduce(0, +) / Float(samples.count)
                let threshold = max(ambient + 12, -50)
                if level > threshold { heard = true; lastLoud = now }
                if !heard && elapsed > 5 { break }                       // speaker said nothing
                if heard && now.timeIntervalSince(lastLoud) > 1.5 { break } // answer finished
                if elapsed > 25 { break }                                  // safety limit
            }
            self.monitor.stop()
            guard !Task.isCancelled, run == self.runID else { return }
            self.isListening = false
            try? await Task.sleep(nanoseconds: 400_000_000)
            self.speakStep(next, run: run)
        }
    }

    private func finish() {
        monitor.stop()
        reset()
    }

    /// Screenshot scene only: shows the "routine running" bar at step 2 without making any sound.
    func showDemoProgress(_ routine: Routine) {
        guard routine.steps.count > 1 else { return }
        routineName = routine.name
        total = routine.steps.count
        step = 2
        currentText = routine.steps[1]
        isSpeaking = true
    }

    private func reset() {
        isSpeaking = false
        isListening = false
        currentText = nil
        routineName = nil
        step = 0
        total = 0
        commandUtterance = nil
        endActivity()
    }

    private func configureAudioSession(listening: Bool) {
        let session = AVAudioSession.sharedInstance()
        if listening && Self.micPermissionGranted {
            try? session.setCategory(.playAndRecord, mode: .default,
                                     options: [.defaultToSpeaker, .duckOthers, .allowBluetoothA2DP])
        } else {
            // .playback plays even when the silent switch is on.
            try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        }
        try? session.setActive(true)
    }

    // MARK: - Live Activity

    private func startActivity(_ routine: Routine) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let attributes = RoutineActivityAttributes(routineName: routine.name, symbol: routine.symbol)
        let state = RoutineActivityAttributes.ContentState(step: 1, total: total, text: queue.first ?? "", listening: false)
        activity = try? Activity.request(attributes: attributes, content: .init(state: state, staleDate: nil))
    }

    private func updateActivity() {
        guard let activity else { return }
        let state = RoutineActivityAttributes.ContentState(step: step, total: total,
                                                          text: currentText ?? "", listening: isListening)
        Task { await activity.update(.init(state: state, staleDate: nil)) }
    }

    private func endActivity() {
        guard let activity else { return }
        self.activity = nil
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }
}

extension SpeechService: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in
            if id == self.commandUtterance { self.commandFinished(run: self.runID) }
        }
    }
}

/// Measures how loud the microphone input is (in dB). Nothing is recorded or stored.
final class AudioLevelMonitor {
    private let engine = AVAudioEngine()
    private let lock = NSLock()
    private var _level: Float = -80
    private var running = false

    var level: Float {
        lock.lock(); defer { lock.unlock() }
        return _level
    }

    func start() throws {
        guard !running else { return }
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let self, let channel = buffer.floatChannelData?[0] else { return }
            let n = Int(buffer.frameLength)
            guard n > 0 else { return }
            var sum: Float = 0
            for i in 0..<n { sum += channel[i] * channel[i] }
            let db = 20 * log10(max(sqrt(sum / Float(n)), 0.000_001))
            self.lock.lock(); self._level = db; self.lock.unlock()
        }
        engine.prepare()
        do {
            try engine.start()
            running = true
        } catch {
            input.removeTap(onBus: 0)
            throw error
        }
    }

    func stop() {
        guard running else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        running = false
        lock.lock(); _level = -80; lock.unlock()
    }
}
