//
//  OCRService.swift
//  QLexi
//
//  Created on 2026/01/18.
//

import Foundation
import Vision
import AppKit

// MARK: - Models

/// OCR 인식 정확도 레벨
internal enum OCRAccuracyLevel: Sendable {
    case fast
    case accurate

    nonisolated internal var recognitionLevel: VNRequestTextRecognitionLevel {
        switch self {
        case .fast:
            return .fast
        case .accurate:
            return .accurate
        }
    }
}

/// 지원 언어
internal enum OCRLanguage: String, CaseIterable, Sendable {
    case korean = "ko-KR"
    case english = "en-US"
    case japanese = "ja-JP"
    case chineseSimplified = "zh-Hans"
    case chineseTraditional = "zh-Hant"

    internal static var allLanguageCodes: [String] {
        allCases.map { $0.rawValue }
    }
}

/// 인식된 텍스트 결과
internal struct OCRTextResult: Identifiable, Sendable {
    internal let id = UUID()
    internal let text: String
    internal let confidence: Float
    internal let boundingBox: CGRect
    internal let normalizedBoundingBox: CGRect

    /// 이미지 좌표계에서의 위치 (좌상단 기준)
    internal func boundingBox(in imageSize: CGSize) -> CGRect {
        let x = normalizedBoundingBox.origin.x * imageSize.width
        let y = (1 - normalizedBoundingBox.origin.y - normalizedBoundingBox.height) * imageSize.height
        let width = normalizedBoundingBox.width * imageSize.width
        let height = normalizedBoundingBox.height * imageSize.height
        return CGRect(x: x, y: y, width: width, height: height)
    }
}

/// OCR 전체 결과
internal struct OCRResult: Sendable {
    internal let textResults: [OCRTextResult]
    internal let fullText: String
    internal let processingTime: TimeInterval

    internal var isEmpty: Bool {
        textResults.isEmpty
    }

    internal var averageConfidence: Float {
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
internal actor OCRService {

    // MARK: - Properties

    private struct OCRConfiguration: Sendable {
        var accuracyLevel: OCRAccuracyLevel
        var languages: [String]
        var minimumConfidence: Float
    }

    private var configuration: OCRConfiguration

    // MARK: - Initialization

    internal init(
        accuracyLevel: OCRAccuracyLevel = .accurate,
        languages: [OCRLanguage] = [.korean, .english],
        minimumConfidence: Float = 0.0
    ) {
        self.configuration = OCRConfiguration(
            accuracyLevel: accuracyLevel,
            languages: languages.map { $0.rawValue },
            minimumConfidence: max(0, min(1, minimumConfidence))
        )
    }

    // MARK: - Configuration

    /// 정확도 레벨 설정
    internal func setAccuracyLevel(_ level: OCRAccuracyLevel) {
        configuration.accuracyLevel = level
    }

    /// 인식 언어 설정
    internal func setLanguages(_ languages: [OCRLanguage]) {
        configuration.languages = languages.map { $0.rawValue }
    }

    /// 최소 신뢰도 설정
    internal func setMinimumConfidence(_ confidence: Float) {
        configuration.minimumConfidence = max(0, min(1, confidence))
    }

    // MARK: - Public Methods

    /// CGImage에서 텍스트 인식
    internal func recognizeText(from cgImage: CGImage) async throws -> OCRResult {
        let startTime = Date()
        let snapshot = configuration
        try Task.checkCancellation()

        return try await withCheckedThrowingContinuation { continuation in
            let request = Self.createTextRecognitionRequest(configuration: snapshot) { result in
                switch result {
                case .success(let observations):
                    let textResults = Self.processObservations(
                        observations,
                        minimumConfidence: snapshot.minimumConfidence
                    )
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
    internal func recognizeText(from nsImage: NSImage) async throws -> OCRResult {
        guard let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw OCRError.invalidImage
        }
        return try await recognizeText(from: cgImage)
    }

    /// 이미지 파일 경로에서 텍스트 인식
    internal func recognizeText(fromFileAt url: URL) async throws -> OCRResult {
        guard let nsImage = NSImage(contentsOf: url) else {
            throw OCRError.invalidImage
        }
        return try await recognizeText(from: nsImage)
    }

    /// Data에서 텍스트 인식
    internal func recognizeText(from imageData: Data) async throws -> OCRResult {
        guard let nsImage = NSImage(data: imageData) else {
            throw OCRError.invalidImage
        }
        return try await recognizeText(from: nsImage)
    }

    /// 특정 영역에서만 텍스트 인식
    internal func recognizeText(from cgImage: CGImage, in region: CGRect) async throws -> OCRResult {
        let startTime = Date()
        let snapshot = configuration
        try Task.checkCancellation()

        return try await withCheckedThrowingContinuation { continuation in
            let request = Self.createTextRecognitionRequest(configuration: snapshot) { result in
                switch result {
                case .success(let observations):
                    let textResults = Self.processObservations(
                        observations,
                        minimumConfidence: snapshot.minimumConfidence
                    )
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
    internal static func supportedLanguages(for level: OCRAccuracyLevel = .accurate) throws -> [String] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = level.recognitionLevel
        return try request.supportedRecognitionLanguages()
    }

    // MARK: - Private Methods

    private static func createTextRecognitionRequest(
        configuration: OCRConfiguration,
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

        request.recognitionLevel = configuration.accuracyLevel.recognitionLevel
        request.recognitionLanguages = configuration.languages
        request.usesLanguageCorrection = true

        return request
    }

    private static func processObservations(
        _ observations: [VNRecognizedTextObservation],
        minimumConfidence: Float
    ) -> [OCRTextResult] {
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
    internal func quickRecognize(
        from cgImage: CGImage,
        languages: [OCRLanguage] = [.korean, .english]
    ) async throws -> String {
        setLanguages(languages)
        let result = try await recognizeText(from: cgImage)
        return result.fullText
    }

    /// 빠른 텍스트 인식 (NSImage)
    internal func quickRecognize(from nsImage: NSImage) async throws -> String {
        let result = try await recognizeText(from: nsImage)
        return result.fullText
    }
}

// MARK: - Convenience Initializers

extension OCRService {

    /// 한국어 전용 OCR 서비스
    internal static var korean: OCRService {
        OCRService(languages: [.korean, .english])
    }

    /// 일본어 전용 OCR 서비스
    internal static var japanese: OCRService {
        OCRService(languages: [.japanese, .english])
    }

    /// 중국어 전용 OCR 서비스
    internal static var chinese: OCRService {
        OCRService(languages: [.chineseSimplified, .chineseTraditional, .english])
    }

    /// 빠른 인식 모드 OCR 서비스
    internal static var fast: OCRService {
        OCRService(accuracyLevel: .fast)
    }

    /// 정확한 인식 모드 OCR 서비스
    internal static var accurate: OCRService {
        OCRService(accuracyLevel: .accurate)
    }
}
