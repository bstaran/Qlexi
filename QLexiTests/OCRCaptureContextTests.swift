@testable import QLexi
import CoreGraphics
import XCTest

final class OCRCaptureContextTests: XCTestCase {
    func testOCRCaptureContextHoldsRectDisplayAndPreset() {
        let rect = CGRect(x: 10, y: 20, width: 100, height: 50)
        let context = OCRCaptureContext(
            rect: rect,
            displayID: CGDirectDisplayID(1),
            recognitionPreset: .japanese
        )
        XCTAssertEqual(context.rect, rect)
        XCTAssertEqual(context.displayID, 1)
        XCTAssertEqual(context.recognitionPreset, .japanese)
        XCTAssertEqual(context.visionLanguages, OCRRecognitionPreset.japanese.visionLanguages)
    }
}
