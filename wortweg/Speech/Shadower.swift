@preconcurrency import AVFoundation
import Foundation
import Speech

/// Listens while the learner repeats a sentence and turns it into text, on device (0034).
/// Uses SpeechTranscriber where the device has it, DictationTranscriber otherwise.
@MainActor
@Observable
final class Shadower {
    enum State: Equatable {
        /// Asking permission and getting the German speech model: once, when the screen opens.
        case preparing
        /// Ready: holding the key starts listening.
        case idle
        /// Held, setting up the analyzer and the microphone.
        case starting
        case listening, transcribing
        case failed(String)
    }

    private(set) var state: State = .preparing
    /// Words heard so far, including the guess still being refined.
    private(set) var heard = ""

    private let engine = AVAudioEngine()
    private var analyzer: SpeechAnalyzer?
    private var input: AsyncStream<AnalyzerInput>.Continuation?
    private var results: Task<String, Error>?
    /// Whether the key is still held. Letting go while starting cancels the start.
    private var held = false

    static let locale = Locale(identifier: "de-DE")

    /// Microphone and speech permission.
    static func requestPermission() async -> Bool {
        let mic = await AVAudioApplication.requestRecordPermission()
        guard mic else { return false }
        return await speechAuthorized()
    }

    /// Nonisolated: iOS calls the answer back on a background queue, and a main-actor closure
    /// there traps (the crash on accepting the prompt).
    nonisolated private static func speechAuthorized() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in continuation.resume(returning: status == .authorized) }
        }
    }

    /// Permission prompts and the speech model download happen here, before the key is held, so
    /// tapping Allow or waiting for a download never happens mid-hold.
    func prepare() async {
        state = .preparing
        guard await Self.requestPermission() else {
            return state = .failed(String(localized: "Izinkan mikrofon dan pengenalan suara di Pengaturan iPhone."))
        }
        do {
            let (module, stream) = makeTranscriber()
            stream.cancel()
            if let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) {
                try await request.downloadAndInstall()
            }
            state = .idle
        } catch {
            state = .failed(String(localized: "Tidak bisa mendengar di perangkat ini."))
        }
    }

    func start() async {
        if state.isFailed { return await prepare() }
        guard state == .idle else { return }
        held = true
        heard = ""
        state = .starting
        do {
            let (module, stream) = makeTranscriber()
            results = stream
            guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [module]) else {
                throw ShadowError.noFormat
            }
            let (sequence, continuation) = AsyncStream<AnalyzerInput>.makeStream()
            input = continuation
            let analyzer = SpeechAnalyzer(modules: [module])
            self.analyzer = analyzer
            try await analyzer.prepareToAnalyze(in: format)
            try await analyzer.start(inputSequence: sequence)
            guard held else {
                await reset()
                return state = .idle
            }
            try startMicrophone(into: continuation, format: format)
            state = .listening
        } catch {
            await reset()
            state = .failed(String(localized: "Tidak bisa mendengar di perangkat ini."))
        }
    }

    /// Stops listening and returns what was heard. Let go before listening began: returns
    /// nothing, and `start` cleans up.
    func stop() async -> String {
        held = false
        guard state == .listening else { return "" }
        state = .transcribing
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        input?.finish()
        try? await analyzer?.finalizeAndFinishThroughEndOfInput()
        let text = (try? await results?.value) ?? heard
        await reset()
        state = .idle
        heard = text.trimmingCharacters(in: .whitespaces)
        return heard
    }

    /// SpeechTranscriber where the device has it, DictationTranscriber otherwise, with a task
    /// that collects its results into `heard`.
    private func makeTranscriber() -> (any SpeechModule, Task<String, Error>) {
        if SpeechTranscriber.isAvailable {
            let transcriber = SpeechTranscriber(locale: Self.locale, preset: .transcription)
            return (
                transcriber,
                Task { [weak self] in
                    var final = ""
                    for try await result in transcriber.results {
                        let text = String(result.text.characters)
                        if result.isFinal { final += text + " " }
                        self?.heard = final + (result.isFinal ? "" : text)
                    }
                    return final
                }
            )
        }
        let transcriber = DictationTranscriber(locale: Self.locale, preset: .shortDictation)
        return (
            transcriber,
            Task { [weak self] in
                var final = ""
                for try await result in transcriber.results {
                    let text = String(result.text.characters)
                    if result.isFinal { final += text + " " }
                    self?.heard = final + (result.isFinal ? "" : text)
                }
                return final
            }
        )
    }

    private func startMicrophone(into continuation: AsyncStream<AnalyzerInput>.Continuation, format: AVAudioFormat)
        throws
    {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
        try session.setActive(true)
        let natural = engine.inputNode.outputFormat(forBus: 0)
        guard let converter = AVAudioConverter(from: natural, to: format) else { throw ShadowError.noFormat }
        engine.inputNode.installTap(
            onBus: 0, bufferSize: 4_096, format: natural,
            block: Self.tap(converter: converter, from: natural, to: format, into: continuation))
        engine.prepare()
        try engine.start()
    }

    /// Built outside the main actor: the tap runs on the audio thread, where a main-actor
    /// closure traps.
    nonisolated private static func tap(
        converter: AVAudioConverter, from natural: AVAudioFormat, to format: AVAudioFormat,
        into continuation: AsyncStream<AnalyzerInput>.Continuation
    ) -> AVAudioNodeTapBlock {
        { buffer, _ in
            let ratio = format.sampleRate / natural.sampleRate
            let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 1
            guard let converted = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else { return }
            var consumed = false
            converter.convert(to: converted, error: nil) { _, status in
                if consumed {
                    status.pointee = .noDataNow
                    return nil
                }
                consumed = true
                status.pointee = .haveData
                return buffer
            }
            continuation.yield(AnalyzerInput(buffer: converted))
        }
    }

    private func reset() async {
        if engine.isRunning {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }
        input?.finish()
        input = nil
        await analyzer?.cancelAndFinishNow()
        analyzer = nil
        results?.cancel()
        results = nil
        // Back to playback only, so spoken German plays like before (0032).
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
    }

    enum ShadowError: Error {
        case noFormat
    }
}

extension Shadower.State {
    var isFailed: Bool {
        if case .failed = self { return true }
        return false
    }
}
