//
//  OCRTranslationPipelineTests.swift
//  QLexiTests
//

import CoreGraphics
import XCTest
@testable import QLexi

final class OCRTranslationPipelineTests: XCTestCase {

    func testRecognizeRegionReturnsRecognizedText() async {
        let capture = MockScreenRegionCapture(
            hasPermission: true,
            image: Self.makeTestImage(),
            captureError: nil
        )
        let ocr = MockImageTextRecognizer(result: .success("  hello  "))
        let pipeline = OCRTranslationPipeline(capture: capture, ocr: ocr)

        let outcome = await pipeline.recognizeRegion(rect: CGRect(x: 0, y: 0, width: 10, height: 10), displayID: 1)

        XCTAssertEqual(outcome, .recognized("hello"))
    }

    func testEmptyTextIsIgnored() async {
        let capture = MockScreenRegionCapture(
            hasPermission: true,
            image: Self.makeTestImage(),
            captureError: nil
        )
        let ocr = MockImageTextRecognizer(result: .success("   \n"))
        let pipeline = OCRTranslationPipeline(capture: capture, ocr: ocr)

        let outcome = await pipeline.recognizeRegion(rect: .zero, displayID: 1)

        XCTAssertEqual(outcome, .ignoredEmptyOrNoText)
    }

    func testNoTextFoundIsIgnored() async {
        let capture = MockScreenRegionCapture(
            hasPermission: true,
            image: Self.makeTestImage(),
            captureError: nil
        )
        let ocr = MockImageTextRecognizer(result: .failure(OCRError.noTextFound))
        let pipeline = OCRTranslationPipeline(capture: capture, ocr: ocr)

        let outcome = await pipeline.recognizeRegion(rect: .zero, displayID: 1)

        XCTAssertEqual(outcome, .ignoredEmptyOrNoText)
    }

    func testPermissionDeniedMapsToOutcome() async {
        let capture = MockScreenRegionCapture(
            hasPermission: false,
            image: nil,
            captureError: nil,
            requestError: ScreenCaptureService.ScreenCaptureError.permissionDenied
        )
        let ocr = MockImageTextRecognizer(result: .success("unused"))
        let pipeline = OCRTranslationPipeline(capture: capture, ocr: ocr)

        let outcome = await pipeline.recognizeRegion(rect: .zero, displayID: 1)

        XCTAssertEqual(outcome, .permissionDenied)
    }

    func testInvalidRectMapsToOutcome() async {
        let capture = MockScreenRegionCapture(
            hasPermission: true,
            image: nil,
            captureError: ScreenCaptureService.ScreenCaptureError.invalidRect
        )
        let ocr = MockImageTextRecognizer(result: .success("unused"))
        let pipeline = OCRTranslationPipeline(capture: capture, ocr: ocr)

        let outcome = await pipeline.recognizeRegion(rect: .zero, displayID: 1)

        XCTAssertEqual(outcome, .invalidRect)
    }

    func testRecognizeRegionAppliesRecognitionLanguages() async {
        let capture = MockScreenRegionCapture(
            hasPermission: true,
            image: Self.makeTestImage(),
            captureError: nil
        )
        let ocr = MockImageTextRecognizer(result: .success("こんにちは"))
        let pipeline = OCRTranslationPipeline(capture: capture, ocr: ocr)

        let outcome = await pipeline.recognizeRegion(
            rect: CGRect(x: 0, y: 0, width: 10, height: 10),
            displayID: 1,
            languages: [.japanese, .english]
        )

        XCTAssertEqual(outcome, .recognized("こんにちは"))
        let used = await ocr.lastLanguages
        XCTAssertEqual(used, [.japanese, .english])
    }

    func testRecognizeImageReturnsRecognizedText() async {
        let ocr = MockImageTextRecognizer(result: .success("  こんにちは  "))
        let pipeline = OCRTranslationPipeline(
            capture: MockScreenRegionCapture(
                hasPermission: true,
                image: Self.makeTestImage(),
                captureError: nil
            ),
            ocr: ocr
        )

        let outcome = await pipeline.recognizeImage(
            Self.makeTestImage(),
            languages: [.japanese, .english]
        )

        XCTAssertEqual(outcome, .recognized("こんにちは"))
        let used = await ocr.lastLanguages
        XCTAssertEqual(used, [.japanese, .english])
    }

    func testRecognizeImageEmptyIsIgnored() async {
        let ocr = MockImageTextRecognizer(result: .success("  \n"))
        let pipeline = OCRTranslationPipeline(
            capture: MockScreenRegionCapture(
                hasPermission: true,
                image: Self.makeTestImage(),
                captureError: nil
            ),
            ocr: ocr
        )

        let outcome = await pipeline.recognizeImage(
            Self.makeTestImage(),
            languages: [.korean, .english]
        )

        XCTAssertEqual(outcome, .ignoredEmptyOrNoText)
    }

    func testCaptureAndRecognizeReturnsImageOnEmptyText() async {
        let image = Self.makeTestImage()
        let capture = MockScreenRegionCapture(
            hasPermission: true,
            image: image,
            captureError: nil
        )
        let ocr = MockImageTextRecognizer(result: .success("   "))
        let pipeline = OCRTranslationPipeline(capture: capture, ocr: ocr)

        let result = await pipeline.captureAndRecognize(
            rect: CGRect(x: 0, y: 0, width: 10, height: 10),
            displayID: 1,
            languages: [.korean, .english]
        )

        XCTAssertEqual(result.outcome, .ignoredEmptyOrNoText)
        XCTAssertNotNil(result.image)
    }

    private static func makeTestImage() -> CGImage {
        let context = CGContext(
            data: nil,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        return context.makeImage()!
    }
}

// MARK: - Mocks

private actor MockScreenRegionCapture: ScreenRegionCapturing {
    private let hasPermission: Bool
    private let image: CGImage?
    private let captureError: Error?
    private let requestError: Error?

    init(
        hasPermission: Bool,
        image: CGImage?,
        captureError: Error?,
        requestError: Error? = nil
    ) {
        self.hasPermission = hasPermission
        self.image = image
        self.captureError = captureError
        self.requestError = requestError
    }

    func checkPermission() async -> Bool {
        hasPermission
    }

    func requestPermission() async throws -> Bool {
        if let requestError {
            throw requestError
        }
        return true
    }

    func captureRegion(_ rect: CGRect, displayID: CGDirectDisplayID?) async throws -> CGImage {
        if let captureError {
            throw captureError
        }
        guard let image else {
            throw ScreenCaptureService.ScreenCaptureError.captureFailedWithNoImage
        }
        return image
    }
}

private actor MockImageTextRecognizer: ImageTextRecognizing {
    private let result: Result<String, Error>
    private(set) var lastLanguages: [OCRLanguage]?

    init(result: Result<String, Error>) {
        self.result = result
    }

    func quickRecognize(from cgImage: CGImage, languages: [OCRLanguage]) async throws -> String {
        lastLanguages = languages
        return try result.get()
    }
}
