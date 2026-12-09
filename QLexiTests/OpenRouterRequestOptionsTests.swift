//
//  OpenRouterRequestOptionsTests.swift
//  QLexiTests
//

@testable import QLexi
import XCTest

final class OpenRouterRequestOptionsTests: XCTestCase {
    func testBalancedWithoutPreferredProvidersOmitsProviderBody() {
        let options = OpenRouterRequestOptions(routingMode: .balanced, preferredProviders: [])
        XCTAssertNil(options.providerBody())
    }

    func testNitroSetsThroughputSort() {
        let options = OpenRouterRequestOptions(routingMode: .nitro)
        let body = options.providerBody()
        XCTAssertEqual(body?["sort"] as? String, "throughput")
    }

    func testFloorSetsPriceSort() {
        let options = OpenRouterRequestOptions(routingMode: .floor)
        let body = options.providerBody()
        XCTAssertEqual(body?["sort"] as? String, "price")
    }

    func testLatencySetsLatencySort() {
        let options = OpenRouterRequestOptions(routingMode: .latency)
        let body = options.providerBody()
        XCTAssertEqual(body?["sort"] as? String, "latency")
    }

    func testPreferredProvidersBecomeOnlyWithoutFallbacks() {
        let options = OpenRouterRequestOptions(
            routingMode: .balanced,
            preferredProviders: ["groq", "cerebras"]
        )
        let body = options.providerBody()
        XCTAssertEqual(body?["only"] as? [String], ["groq", "cerebras"])
        XCTAssertEqual(body?["allow_fallbacks"] as? Bool, false)
        XCTAssertNil(body?["order"])
        XCTAssertNil(body?["sort"])
    }

    func testPreferredProvidersParsingTrimsAndSplits() {
        let providers = OpenRouterRequestOptions.preferredProviders(from: " groq, cerebras ;  deepinfra ")
        XCTAssertEqual(providers, ["groq", "cerebras", "deepinfra"])
    }
}
