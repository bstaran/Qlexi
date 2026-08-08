//
//  TranslationPromptBuilder.swift
//  ELQ
//

import Foundation

// MARK: - Translation Prompt Builder

nonisolated internal func translationLanguageName(for code: String) -> String {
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

nonisolated func translationPrompt(sourceLanguage: String, targetLanguage: String, text: String) -> String {
    let trimmedSource = sourceLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
    let trimmedTarget = targetLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
    let normalizedSource = trimmedSource.lowercased()
    let normalizedTarget = trimmedTarget.lowercased()

    let sourceCode = (normalizedSource.isEmpty || normalizedSource == "auto") ? "auto" : trimmedSource
    let targetCode = normalizedTarget.isEmpty ? "en" : trimmedTarget

    let sourceName = translationLanguageName(for: sourceCode)
    let targetName = translationLanguageName(for: targetCode)

    return """
You are an expert translator from \(sourceName) (\(sourceCode)) to \(targetName) (\(targetCode)).

Translate the text so that it reads naturally and fluently to a native \(targetName) speaker.

Requirements:
- Preserve the original meaning, intent, tone, and level of formality.
- Prefer natural \(targetName) expressions and sentence structures over literal word-for-word translation.
- Adapt idioms, cultural references, and implied meanings when necessary, without adding or removing information.
- Preserve paragraph breaks, lists, punctuation, names, numbers, and technical terms where appropriate.
- If the source text is ambiguous, choose the interpretation most strongly supported by its context.
- Must write the result in \(targetName) (\(targetCode)).
- Do not return the source text unchanged when the source and target languages differ, even for a single word.
- Do not explain the translation or include notes.
- Return only the translated text.

Please translate the following \(sourceName) text into \(targetName):

\(text)
"""
}
