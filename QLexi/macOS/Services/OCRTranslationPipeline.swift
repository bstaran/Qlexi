//
//  OCRTranslationPipeline.swift
//  QLexi
//

import CoreGraphics
import Foundation

// MARK: - Outcome

enum OCRCaptureOutcome: Equatable, Sendable {
    case recognized(String)
    case ignoredEmptyOrNoText
    case permissionDenied
    case invalidRect
    case failed(message: String)
}

struct OCRCaptureResult {
    let outcome: OCRCaptureOutcome
    let image: CGImage?
}

// MARK: - Seams

protocol ScreenRegionCapturing: Actor {
    func checkPermission() async -> Bool
    func requestPermission() async throws -> Bool
    func captureRegion(_ rect: CGRect, displayID: CGDirectDisplayID?) async throws -> CGImage
}

protocol ImageTextRecognizing: Actor {
    func quickRecognize(from cgImage: CGImage, languages: [OCRLanguage]) async throws -> String
}

// MARK: - Pipeline

/// Capture → OCR → 텍스트 결과까지를 한 interface 뒤에 둔다.
actor OCRTranslationPipeline {
    static let shared = OCRTranslationPipeline()

    private let capture: any ScreenRegionCapturing
    private let ocr: any ImageTextRecognizing

    init(
        capture: any ScreenRegionCapturing = ScreenCaptureService.shared,
        ocr: any ImageTextRecognizing = OCRService.korean
    ) {
        self.capture = capture
        self.ocr = ocr
    }

    func recognizeRegion(
        rect: CGRect,
        displayID: CGDirectDisplayID,
        languages: [OCRLanguage] = [.korean, .english]
    ) async -> OCRCaptureOutcome {
        let result = await captureAndRecognize(rect: rect, displayID: displayID, languages: languages)
        return result.outcome
    }

    /// 캡처와 OCR을 수행하고, 인식 재시도용 이미지를 함께 반환한다.
    /// 권한/영역/캡처 실패 시 `image`는 nil이다.
    func captureAndRecognize(
        rect: CGRect,
        displayID: CGDirectDisplayID,
        languages: [OCRLanguage] = [.korean, .english]
    ) async -> OCRCaptureResult {
        do {
            let hasPermission = await capture.checkPermission()
            if !hasPermission {
                _ = try await capture.requestPermission()
            }

            let cgImage = try await capture.captureRegion(rect, displayID: displayID)
            let outcome = await recognizeImage(cgImage, languages: languages)
            switch outcome {
            case .recognized, .ignoredEmptyOrNoText:
                return OCRCaptureResult(outcome: outcome, image: cgImage)
            case .permissionDenied, .invalidRect, .failed:
                return OCRCaptureResult(outcome: outcome, image: nil)
            }
        } catch ScreenCaptureService.ScreenCaptureError.permissionDenied {
            return OCRCaptureResult(outcome: .permissionDenied, image: nil)
        } catch ScreenCaptureService.ScreenCaptureError.invalidRect {
            return OCRCaptureResult(outcome: .invalidRect, image: nil)
        } catch {
            return OCRCaptureResult(outcome: .failed(message: error.localizedDescription), image: nil)
        }
    }

    /// 이미 캡처된 이미지에 대해 OCR만 수행한다 (언어 변경 재시도용).
    func recognizeImage(
        _ cgImage: CGImage,
        languages: [OCRLanguage] = [.korean, .english]
    ) async -> OCRCaptureOutcome {
        do {
            let recognizedText = try await ocr.quickRecognize(from: cgImage, languages: languages)
            let trimmed = recognizedText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                return .ignoredEmptyOrNoText
            }
            return .recognized(trimmed)
        } catch OCRError.noTextFound {
            return .ignoredEmptyOrNoText
        } catch {
            return .failed(message: error.localizedDescription)
        }
    }
}

// MARK: - Adapters

extension ScreenCaptureService: ScreenRegionCapturing {}

extension OCRService: ImageTextRecognizing {}
