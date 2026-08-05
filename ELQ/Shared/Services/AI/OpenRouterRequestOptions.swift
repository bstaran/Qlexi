//
//  OpenRouterRequestOptions.swift
//  ELQ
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
        switch self {
        case .balanced: return "Balanced"
        case .nitro: return "Fastest"
        case .floor: return "Cheapest"
        case .latency: return "Lowest Latency"
        }
    }

    nonisolated var detail: String {
        switch self {
        case .balanced:
            return "Default load balancing across providers"
        case .nitro:
            return "Prefer highest throughput (tokens/sec)"
        case .floor:
            return "Prefer lowest price"
        case .latency:
            return "Prefer lowest time-to-first-token"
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
    /// OpenRouter upstream provider slug 우선순위 (예: groq, cerebras)
    var preferredProviders: [String]

    init(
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

        let order = preferredProviders
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.isEmpty == false }
        if order.isEmpty == false {
            body["order"] = order
            body["allow_fallbacks"] = true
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
