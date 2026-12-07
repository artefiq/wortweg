@preconcurrency import AVFoundation
import Foundation
import Speech

/// Listens while the learner repeats a sentence and turns it into text, on device (0034).
/// Uses SpeechTranscriber where the device has it, DictationTranscriber otherwise.
@MainActor
@Observable
final class Shadower {
    enum State: Equatable {
        case idle, preparing, listening, transcribing
        case failed(String)
    }

    private(set) var state: State = .idle
    /// Words heard so far, including the guess still being refined.
    private(set) var heard = ""

    private let engine = AVAudioEngine()
    private var analyzer: SpeechAnalyzer?
    private var input: AsyncStream<AnalyzerInput>.Continuation?
    private var results: Task<String, Error>?

    static let locale = Locale(identifier: "de-DE")

    /// Microphone and speech permission, asked the first time shadowing starts.
    static func requestPermission() async -> Bool {
        let mic = await AVAudioApplication.requestRecordPermission()
        let speech = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0 == .authorized) }
        }
        return mic && speech
    }

    func start() async {
        guard state == .idle || state.isFailed else { return }
        heard = ""
        state = .preparing
        do {
            guard await Self.requestPermission() else {
                return state = .failed(String(localized: "Izinkan mikrofon dan pengenalan suara di Pengaturan iPhone."))
            }
            let module: any SpeechModule
            let stream: Task<String, Error>
            if SpeechTranscriber.isAvailable {
                let transcriber = SpeechTranscriber(locale: Self.locale, preset: .transcription)
                module = transcriber
                stream = Task { [weak self] in
                    var final = ""
                    for try await result in transcriber.results {
                        let text = String(result.text.characters)
                        if result.isFinal { final += text + " " }
                        self?.heard = final + (result.isFinal ? "" : text)
                    }
                    return final
                }
            } else {
                let transcriber = DictationTranscriber(locale: Self.locale, preset: .shortDictation)
                module = transcriber
                stream = Task { [weak self] in
                    var final = ""
                    for try await result in transcriber.results {
                        let text = String(result.text.characters)
                        if result.isFinal { final += text + " " }
                        self?.heard = final + (result.isFinal ? "" : text)
                    }
                    return final
                }
            }
            results = stream
            if let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) {
                try await request.downloadAndInstall()
            }
            guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [module]) else {
                throw ShadowError.noFormat
            }
            let (sequence, continuation) = AsyncStream<AnalyzerInput>.makeStream()
            input = continuation
            let analyzer = SpeechAnalyzer(modules: [module])
            self.analyzer = analyzer
            try await analyzer.prepareToAnalyze(in: format)
            try await analyzer.start(inputSequence: sequence)
            try startMicrophone(into: continuation, format: format)
            state = .listening
        } catch {
            await reset()
            state = .failed(String(localized: "Tidak bisa mendengar di perangkat ini."))
        }
    }

    /// Stops listening and returns what was heard.
    func stop() async -> String {
        guard state == .listening else {
            await reset()
            return heard
        }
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

    private func startMicrophone(into continuation: AsyncStream<AnalyzerInput>.Continuation, format: AVAudioFormat)
        throws
    {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
        try session.setActive(true)
        let natural = engine.inputNode.outputFormat(forBus: 0)
        guard let converter = AVAudioConverter(from: natural, to: format) else { throw ShadowError.noFormat }
        engine.inputNode.installTap(onBus: 0, bufferSize: 4_096, format: natural) { buffer, _ in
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
        engine.prepare()
        try engine.start()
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
