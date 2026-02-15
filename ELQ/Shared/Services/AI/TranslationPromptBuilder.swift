//
//  TranslationPromptBuilder.swift
//  ELQ
//

import Foundation

// MARK: - Translation Prompt Builder

nonisolated func translationPrompt(sourceLanguage: String, targetLanguage: String, text: String) -> String {
    let trimmedSource = sourceLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
    let trimmedTarget = targetLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
    let normalizedSource = trimmedSource.lowercased()
    let normalizedTarget = trimmedTarget.lowercased()

    let sourceCode = (normalizedSource.isEmpty || normalizedSource == "auto") ? "auto" : trimmedSource
    let targetCode = normalizedTarget.isEmpty ? "en" : trimmedTarget

    func languageName(for code: String) -> String {
        switch code.lowercased() {
        case "auto":
            return "auto-detected language"
        case "ko":
            return "Korean"
        case "en":
            return "English"
        case "ja":
            return "Japanese"
        case "zh-hans":
            return "Chinese (Simplified)"
        case "es":
            return "Spanish"
        case "fr":
            return "French"
        case "de":
            return "German"
        default:
            return code
        }
    }

    let sourceName = languageName(for: sourceCode)
    let targetName = languageName(for: targetCode)

    return """
You are a professional \(sourceName) (\(sourceCode)) to \(targetName) (\(targetCode)) translator. Your goal is to accurately convey the meaning and nuances of the original \(sourceName) text while adhering to \(targetName) grammar, vocabulary, and cultural sensitivities.
Produce only the \(targetName) translation, without any additional explanations or commentary. Please translate the following \(sourceName) text into \(targetName):

\(text)
"""
}
