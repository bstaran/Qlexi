import XCTest
@testable import QLexi

final class AIServiceFactoryTests: XCTestCase {

    func testFactoryReturnsServiceForEachProvider() async {
        let providers: [AIProvider] = [.claude, .openai, .xai, .openrouter, .gemini, .ollama]

        for provider in providers {
            let configuration = AIServiceConfiguration(
                apiKey: "test-key",
                provider: provider,
                model: "test-model"
            )

            let service = AIServiceFactory.create(configuration: configuration)
            let resolvedProvider = await service.provider
            XCTAssertEqual(resolvedProvider, provider)
        }
    }
}
