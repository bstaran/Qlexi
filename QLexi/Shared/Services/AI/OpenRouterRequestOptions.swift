//
//  OpenRouterRequestOptions.swift
//  QLexi
//

import Foundation

// MARK: - OpenRouter Routing Mode

enum OpenRouterRoutingMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case balanced
    case nitro
    case floor
    case latency

    nonisolated var id: String { rawValue }

    nonisolated var displayName: String {
        displayName(in: L10n.resolvedLanguage())
    }

    nonisolated func displayName(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .balanced:
            return language.text(ko: "균형", en: "Balanced")
        case .nitro:
            return language.text(ko: "최고 속도", en: "Fastest")
        case .floor:
            return language.text(ko: "최저 비용", en: "Cheapest")
        case .latency:
            return language.text(ko: "최저 지연", en: "Lowest Latency")
        }
    }

    nonisolated var detail: String {
        detail(in: L10n.resolvedLanguage())
    }

    nonisolated func detail(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .balanced:
            return language.text(
                ko: "프로바이더 간 기본 부하 분산",
                en: "Default load balancing across providers"
            )
        case .nitro:
            return language.text(
                ko: "가장 높은 처리 속도(토큰/초) 우선",
                en: "Prefer highest throughput (tokens/sec)"
            )
        case .floor:
            return language.text(
                ko: "가장 낮은 비용 우선",
                en: "Prefer lowest price"
            )
        case .latency:
            return language.text(
                ko: "첫 토큰 응답 지연 최소화 우선",
                en: "Prefer lowest time-to-first-token"
            )
        }
    }

    /// OpenRouter `provider.sort` 값. balanced는 sort를 넣지 않는다.
    nonisolated var providerSortValue: String? {
        switch self {
        case .balanced: return nil
        case .nitro: return "throughput"
        case .floor: return "price"
        case .latency: return "latency"
        }
    }
}

// MARK: - OpenRouter Request Options

struct OpenRouterRequestOptions: Equatable, Sendable {
    var routingMode: OpenRouterRoutingMode
    /// OpenRouter upstream provider slug 고정 목록 (예: groq, cerebras)
    var preferredProviders: [String]

    nonisolated init(
        routingMode: OpenRouterRoutingMode = .balanced,
        preferredProviders: [String] = []
    ) {
        self.routingMode = routingMode
        self.preferredProviders = preferredProviders
    }

    /// `provider` 요청 바디. 비어 있으면 nil.
    nonisolated func providerBody() -> [String: Any]? {
        var body: [String: Any] = [:]

        if let sort = routingMode.providerSortValue {
            body["sort"] = sort
        }

        let only = preferredProviders
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.isEmpty == false }
        if only.isEmpty == false {
            body["only"] = only
            body["allow_fallbacks"] = false
        }

        return body.isEmpty ? nil : body
    }

    nonisolated static func preferredProviders(from raw: String) -> [String] {
        raw
            .split(whereSeparator: { $0 == "," || $0 == ";" || $0.isNewline })
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.isEmpty == false }
    }

    nonisolated static func preferredProvidersRaw(from providers: [String]) -> String {
        providers.joined(separator: ", ")
    }
}
