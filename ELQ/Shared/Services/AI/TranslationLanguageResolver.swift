import Foundation

enum TranslationLanguageResolver {
    struct Result: Equatable {
        let source: String
        let target: String
    }

    static func resolve(
        source: String,
        target: String,
        primary: String,
        secondary: String,
        detected: String?
    ) -> Result {
        guard source == "auto" else {
            return Result(source: source, target: target)
        }
        guard let detected, detected == target else {
            return Result(source: "auto", target: target)
        }
        if target == primary {
            return Result(source: detected, target: secondary)
        }
        if target == secondary {
            return Result(source: detected, target: primary)
        }
        return Result(source: "auto", target: target)
    }
}
