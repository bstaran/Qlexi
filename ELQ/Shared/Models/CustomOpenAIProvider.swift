import Foundation

struct CustomOpenAIProvider: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var name: String
    var baseURL: String
    var modelName: String
    var reasoningEffort: String?
    var createdAt: Date
    var updatedAt: Date
}
