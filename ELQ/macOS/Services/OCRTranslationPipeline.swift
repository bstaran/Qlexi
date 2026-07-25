//
//  OCRTranslationPipeline.swift
//  ELQ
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
        do {
            let hasPermission = await capture.checkPermission()
            if !hasPermission {
                _ = try await capture.requestPermission()
            }

            let cgImage = try await capture.captureRegion(rect, displayID: displayID)
            let recognizedText = try await ocr.quickRecognize(from: cgImage, languages: languages)
            let trimmed = recognizedText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                return .ignoredEmptyOrNoText
            }
            return .recognized(trimmed)
        } catch ScreenCaptureService.ScreenCaptureError.permissionDenied {
            return .permissionDenied
        } catch ScreenCaptureService.ScreenCaptureError.invalidRect {
            return .invalidRect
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
