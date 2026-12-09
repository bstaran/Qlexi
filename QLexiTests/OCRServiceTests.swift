import XCTest
import Vision
@testable import QLexi

final class OCRServiceTests: XCTestCase {

    func testOCRAccuracyLevelRecognitionLevelMapping() {
        XCTAssertEqual(OCRAccuracyLevel.fast.recognitionLevel, .fast)
        XCTAssertEqual(OCRAccuracyLevel.accurate.recognitionLevel, .accurate)
    }

    func testOCRLanguageAllLanguageCodesContainsCoreLanguages() {
        let codes = OCRLanguage.allLanguageCodes

        XCTAssertTrue(codes.contains("ko-KR"))
        XCTAssertTrue(codes.contains("en-US"))
        XCTAssertTrue(codes.contains("ja-JP"))
        XCTAssertTrue(codes.contains("zh-Hans"))
        XCTAssertTrue(codes.contains("zh-Hant"))
    }

    func testOCRTextResultBoundingBoxConvertsCoordinates() {
        let textResult = OCRTextResult(
            text: "hello",
            confidence: 0.9,
            boundingBox: CGRect(x: 0.25, y: 0.5, width: 0.2, height: 0.3),
            normalizedBoundingBox: CGRect(x: 0.25, y: 0.5, width: 0.2, height: 0.3)
        )

        let converted = textResult.boundingBox(in: CGSize(width: 200, height: 100))

        XCTAssertEqual(converted.origin.x, 50, accuracy: 0.001)
        XCTAssertEqual(converted.origin.y, 20, accuracy: 0.001)
        XCTAssertEqual(converted.width, 40, accuracy: 0.001)
        XCTAssertEqual(converted.height, 30, accuracy: 0.001)
    }

    func testOCRResultAverageConfidenceIsZeroWhenEmpty() {
        let result = OCRResult(textResults: [], fullText: "", processingTime: 0)

        XCTAssertTrue(result.isEmpty)
        XCTAssertEqual(result.averageConfidence, 0)
    }

    func testOCRResultAverageConfidenceCalculatesMean() {
        let results = [
            OCRTextResult(
                text: "a",
                confidence: 0.3,
                boundingBox: .zero,
                normalizedBoundingBox: .zero
            ),
            OCRTextResult(
                text: "b",
                confidence: 0.9,
                boundingBox: .zero,
                normalizedBoundingBox: .zero
            )
        ]
        let result = OCRResult(textResults: results, fullText: "a\nb", processingTime: 0.1)

        XCTAssertEqual(result.averageConfidence, 0.6, accuracy: 0.001)
    }

    func testRecognizeTextWithEmptyDataThrowsInvalidImage() async {
        let service = OCRService()

        do {
            _ = try await service.recognizeText(from: Data())
            XCTFail("invalidImage 에러가 발생해야 합니다.")
        } catch let error as OCRError {
            guard case .invalidImage = error else {
                return XCTFail("예상하지 못한 에러: \(error)")
            }
        } catch {
            XCTFail("예상하지 못한 에러 타입: \(error)")
        }
    }

    func testRecognizeTextFromMissingFileThrowsInvalidImage() async {
        let service = OCRService()
        let missingURL = URL(fileURLWithPath: "/tmp/qlexi_missing_ocr_\(UUID().uuidString).png")

        do {
            _ = try await service.recognizeText(fromFileAt: missingURL)
            XCTFail("invalidImage 에러가 발생해야 합니다.")
        } catch let error as OCRError {
            guard case .invalidImage = error else {
                return XCTFail("예상하지 못한 에러: \(error)")
            }
        } catch {
            XCTFail("예상하지 못한 에러 타입: \(error)")
        }
    }

    func testSupportedLanguagesReturnsWithoutThrow() throws {
        let supported = try OCRService.supportedLanguages(for: .accurate)
        XCTAssertFalse(supported.isEmpty)
    }
}
