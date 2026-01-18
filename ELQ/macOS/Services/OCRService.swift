//
//  OCRService.swift
//  ELQ
//
//  Created on 2026/01/18.
//

import Foundation
import Vision
import AppKit

// MARK: - Models

/// OCR 인식 정확도 레벨
enum OCRAccuracyLevel {
    case fast
    case accurate

    var recognitionLevel: VNRequestTextRecognitionLevel {
        switch self {
        case .fast:
            return .fast
        case .accurate:
            return .accurate
        }
    }
}

/// 지원 언어
enum OCRLanguage: String, CaseIterable {
    case korean = "ko-KR"
    case english = "en-US"
    case japanese = "ja-JP"
    case chineseSimplified = "zh-Hans"
    case chineseTraditional = "zh-Hant"

    static var allLanguageCodes: [String] {
        allCases.map { $0.rawValue }
    }
}

/// 인식된 텍스트 결과
struct OCRTextResult: Identifiable {
    let id = UUID()
    let text: String
    let confidence: Float
    let boundingBox: CGRect
    let normalizedBoundingBox: CGRect

    /// 이미지 좌표계에서의 위치 (좌상단 기준)
    func boundingBox(in imageSize: CGSize) -> CGRect {
        let x = normalizedBoundingBox.origin.x * imageSize.width
        let y = (1 - normalizedBoundingBox.origin.y - normalizedBoundingBox.height) * imageSize.height
        let width = normalizedBoundingBox.width * imageSize.width
        let height = normalizedBoundingBox.height * imageSize.height
        return CGRect(x: x, y: y, width: width, height: height)
    }
}

/// OCR 전체 결과
struct OCRResult {
    let textResults: [OCRTextResult]
    let fullText: String
    let processingTime: TimeInterval

    var isEmpty: Bool {
        textResults.isEmpty
    }

    var averageConfidence: Float {
        guard !textResults.isEmpty else { return 0 }
        return textResults.reduce(0) { $0 + $1.confidence } / Float(textResults.count)
    }
}

/// OCR 오류
enum OCRError: LocalizedError {
    case invalidImage
    case processingFailed(Error)
    case noTextFound
    case unsupportedLanguage(String)

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return "유효하지 않은 이미지입니다."
        case .processingFailed(let error):
            return "텍스트 인식 처리 실패: \(error.localizedDescription)"
        case .noTextFound:
            return "이미지에서 텍스트를 찾을 수 없습니다."
        case .unsupportedLanguage(let language):
            return "지원하지 않는 언어입니다: \(language)"
        }
    }
}

// MARK: - OCRService

/// Vision framework 기반 OCR 서비스
final class OCRService {

    // MARK: - Properties

    private var accuracyLevel: OCRAccuracyLevel
    private var languages: [String]
    private var minimumConfidence: Float

    // MARK: - Initialization

    init(
        accuracyLevel: OCRAccuracyLevel = .accurate,
        languages: [OCRLanguage] = [.korean, .english],
        minimumConfidence: Float = 0.0
    ) {
        self.accuracyLevel = accuracyLevel
        self.languages = languages.map { $0.rawValue }
        self.minimumConfidence = minimumConfidence
    }

    // MARK: - Configuration

    /// 정확도 레벨 설정
    func setAccuracyLevel(_ level: OCRAccuracyLevel) {
        self.accuracyLevel = level
    }

    /// 인식 언어 설정
    func setLanguages(_ languages: [OCRLanguage]) {
        self.languages = languages.map { $0.rawValue }
    }

    /// 최소 신뢰도 설정
    func setMinimumConfidence(_ confidence: Float) {
        self.minimumConfidence = max(0, min(1, confidence))
    }

    // MARK: - Public Methods

    /// CGImage에서 텍스트 인식
    func recognizeText(from cgImage: CGImage) async throws -> OCRResult {
        let startTime = Date()

        return try await withCheckedThrowingContinuation { continuation in
            let request = createTextRecognitionRequest { result in
                switch result {
                case .success(let observations):
                    let textResults = self.processObservations(observations)
                    let fullText = textResults.map { $0.text }.joined(separator: "\n")
                    let processingTime = Date().timeIntervalSince(startTime)

                    let ocrResult = OCRResult(
                        textResults: textResults,
                        fullText: fullText,
                        processingTime: processingTime
                    )
                    continuation.resume(returning: ocrResult)

                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: OCRError.processingFailed(error))
            }
        }
    }

    /// NSImage에서 텍스트 인식
    func recognizeText(from nsImage: NSImage) async throws -> OCRResult {
        guard let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw OCRError.invalidImage
        }
        return try await recognizeText(from: cgImage)
    }

    /// 이미지 파일 경로에서 텍스트 인식
    func recognizeText(fromFileAt url: URL) async throws -> OCRResult {
        guard let nsImage = NSImage(contentsOf: url) else {
            throw OCRError.invalidImage
        }
        return try await recognizeText(from: nsImage)
    }

    /// Data에서 텍스트 인식
    func recognizeText(from imageData: Data) async throws -> OCRResult {
        guard let nsImage = NSImage(data: imageData) else {
            throw OCRError.invalidImage
        }
        return try await recognizeText(from: nsImage)
    }

    /// 특정 영역에서만 텍스트 인식
    func recognizeText(from cgImage: CGImage, in region: CGRect) async throws -> OCRResult {
        let startTime = Date()

        return try await withCheckedThrowingContinuation { continuation in
            let request = createTextRecognitionRequest { result in
                switch result {
                case .success(let observations):
                    let textResults = self.processObservations(observations)
                    let fullText = textResults.map { $0.text }.joined(separator: "\n")
                    let processingTime = Date().timeIntervalSince(startTime)

                    let ocrResult = OCRResult(
                        textResults: textResults,
                        fullText: fullText,
                        processingTime: processingTime
                    )
                    continuation.resume(returning: ocrResult)

                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }

            // 관심 영역 설정 (정규화된 좌표)
            request.regionOfInterest = region

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: OCRError.processingFailed(error))
            }
        }
    }

    /// 지원되는 언어 목록 조회
    static func supportedLanguages(for level: OCRAccuracyLevel = .accurate) throws -> [String] {
        let revision = VNRecognizeTextRequestRevision3
        return try VNRecognizeTextRequest.supportedRecognitionLanguages(
            for: level.recognitionLevel,
            revision: revision
        )
    }

    // MARK: - Private Methods

    private func createTextRecognitionRequest(
        completion: @escaping (Result<[VNRecognizedTextObservation], OCRError>) -> Void
    ) -> VNRecognizeTextRequest {
        let request = VNRecognizeTextRequest { request, error in
            if let error = error {
                completion(.failure(.processingFailed(error)))
                return
            }

            guard let observations = request.results as? [VNRecognizedTextObservation] else {
                completion(.success([]))
                return
            }

            completion(.success(observations))
        }

        request.recognitionLevel = accuracyLevel.recognitionLevel
        request.recognitionLanguages = languages
        request.usesLanguageCorrection = true

        return request
    }

    private func processObservations(_ observations: [VNRecognizedTextObservation]) -> [OCRTextResult] {
        return observations.compactMap { observation -> OCRTextResult? in
            guard let topCandidate = observation.topCandidates(1).first else {
                return nil
            }

            let confidence = topCandidate.confidence
            guard confidence >= minimumConfidence else {
                return nil
            }

            let boundingBox = observation.boundingBox

            return OCRTextResult(
                text: topCandidate.string,
                confidence: confidence,
                boundingBox: boundingBox,
                normalizedBoundingBox: boundingBox
            )
        }
    }
}

// MARK: - Extensions

extension OCRService {

    /// 빠른 텍스트 인식 (결과 문자열만 반환)
    func quickRecognize(from cgImage: CGImage) async throws -> String {
        let result = try await recognizeText(from: cgImage)
        return result.fullText
    }

    /// 빠른 텍스트 인식 (NSImage)
    func quickRecognize(from nsImage: NSImage) async throws -> String {
        let result = try await recognizeText(from: nsImage)
        return result.fullText
    }
}

// MARK: - Convenience Initializers

extension OCRService {

    /// 한국어 전용 OCR 서비스
    static var korean: OCRService {
        OCRService(languages: [.korean, .english])
    }

    /// 일본어 전용 OCR 서비스
    static var japanese: OCRService {
        OCRService(languages: [.japanese, .english])
    }

    /// 중국어 전용 OCR 서비스
    static var chinese: OCRService {
        OCRService(languages: [.chineseSimplified, .chineseTraditional, .english])
    }

    /// 빠른 인식 모드 OCR 서비스
    static var fast: OCRService {
        OCRService(accuracyLevel: .fast)
    }

    /// 정확한 인식 모드 OCR 서비스
    static var accurate: OCRService {
        OCRService(accuracyLevel: .accurate)
    }
}
