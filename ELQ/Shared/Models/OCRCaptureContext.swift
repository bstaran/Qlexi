import CoreGraphics
import Foundation

struct OCRCaptureContext: Equatable, Sendable {
    var rect: CGRect
    var displayID: CGDirectDisplayID
    var recognitionPreset: OCRRecognitionPreset

    var visionLanguages: [OCRLanguage] { recognitionPreset.visionLanguages }
    var sourceLanguage: String { recognitionPreset.translationSourceCode }
}
