import AVFoundation

// MARK: - TTSError

internal enum TTSError: LocalizedError {
    case noVoiceAvailable(languageCode: String)
    case synthesizeFailed(Error)

    var errorDescription: String? {
        switch self {
        case .noVoiceAvailable(let languageCode):
            return "'\(languageCode)' 언어에 사용 가능한 음성이 없습니다."
        case .synthesizeFailed(let error):
            return "음성 합성 실패: \(error.localizedDescription)"
        }
    }
}

// MARK: - TTSService

@MainActor
@Observable
final class TTSService: NSObject, AVSpeechSynthesizerDelegate {

    // MARK: - Properties

    static let shared = TTSService()
    private let synthesizer = AVSpeechSynthesizer()
    private(set) var isSpeaking: Bool = false
    private(set) var currentText: String = ""

    // MARK: - Initialization

    private override init() {
        super.init()
        synthesizer.delegate = self
    }

    // MARK: - Public Methods

    internal func speak(text: String, languageCode: String) {
        stopIfSpeaking()

        let bcp47 = TTSService.bcp47Code(from: languageCode)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: bcp47)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance.pitchMultiplier = 1.0

        currentText = text
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    internal func speakWord(word: String, languageCode: String) {
        stopIfSpeaking()

        let bcp47 = TTSService.bcp47Code(from: languageCode)
        let utterance = AVSpeechUtterance(string: word)
        utterance.voice = AVSpeechSynthesisVoice(language: bcp47)
        utterance.rate = 0.35
        utterance.pitchMultiplier = 1.0

        currentText = word
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    internal func stop() {
        stopIfSpeaking()
    }

    // MARK: - Private Methods

    private func stopIfSpeaking() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    // MARK: - Language Mapping

    internal static func bcp47Code(from qlexiLanguageCode: String) -> String {
        switch qlexiLanguageCode {
        case "ko":
            return "ko-KR"
        case "en":
            return "en-US"
        case "ja":
            return "ja-JP"
        case "zh-Hans":
            return "zh-Hans"
        case "es":
            return "es-ES"
        case "fr":
            return "fr-FR"
        case "de":
            return "de-DE"
        default:
            return "en-US"
        }
    }

    // MARK: - AVSpeechSynthesizerDelegate

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        Task { @MainActor in
            self.isSpeaking = false
            self.currentText = ""
        }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        Task { @MainActor in
            self.isSpeaking = false
            self.currentText = ""
        }
    }
}
