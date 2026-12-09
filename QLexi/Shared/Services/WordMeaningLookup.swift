//
//  WordMeaningLookup.swift
//  QLexi
//

import Foundation

// MARK: - Word Meaning Lookup

/// Word Meaning 조회: 프롬프트 → AI 호출 → JSON 파싱 → 표시 세그먼트.
enum WordMeaningLookup {
    internal static func lookup(
        word: String,
        sentence: String,
        targetLanguage: String,
        using service: any AIService
    ) async throws -> WordMeaningInfo {
        let response = try await service.chat(messages: [
            Message(
                role: .user,
                content: prompt(word: word, sentence: sentence, targetLanguage: targetLanguage)
            )
        ])
        return parse(response)
    }

    internal static func prompt(word: String, sentence: String, targetLanguage: String) -> String {
        let trimmedTarget = targetLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetCode = trimmedTarget.isEmpty ? "en" : trimmedTarget
        let targetName = translationLanguageName(for: targetCode)

        return """
        Return only a JSON object for the word "\(word)" in this sentence:
        "\(sentence)"

        Write "meaning" and "usage" exclusively in \(targetName) (\(targetCode)).
        Do not write meaning/usage in another language.
        Do not translate "forms" or "baseForm" values; preserve the original word form and script.

        Use this JSON schema:
        {
          "meaning": "A concise dictionary meaning in \(targetName)",
          "usage": "A concise one-to-two sentence explanation of this sentence usage in \(targetName)",
          "forms": "English verbs/adjectives only: labeled forms, e.g. 'past: went, p.p.: gone'; otherwise null",
          "baseForm": "The base form when the word is inflected; otherwise null"
        }
        """
    }

    static func parse(_ response: String) -> WordMeaningInfo {
        let trimmed = response.trimmingCharacters(in: .whitespacesAndNewlines)

        let jsonString: String
        if let startIndex = trimmed.firstIndex(of: "{"),
           let endIndex = trimmed.lastIndex(of: "}") {
            jsonString = String(trimmed[startIndex...endIndex])
        } else {
            return WordMeaningInfo(meaning: trimmed, usage: "", forms: nil, baseForm: nil)
        }

        guard let data = jsonString.data(using: .utf8) else {
            return WordMeaningInfo(meaning: trimmed, usage: "", forms: nil, baseForm: nil)
        }

        do {
            let decoded = try JSONDecoder().decode(WordMeaningInfo.self, from: data)
            return WordMeaningInfo(
                meaning: decoded.meaning,
                usage: decoded.usage,
                forms: decoded.forms == "null" ? nil : decoded.forms,
                baseForm: decoded.baseForm == "null" ? nil : decoded.baseForm
            )
        } catch {
            return WordMeaningInfo(meaning: trimmed, usage: "", forms: nil, baseForm: nil)
        }
    }

    static func displaySegments(
        word: String,
        info: WordMeaningInfo
    ) -> [VocabularyVerbFormsDisplay.Segment]? {
        VocabularyVerbFormsDisplay.segments(
            word: word,
            baseForm: info.baseForm,
            forms: info.forms
        )
    }
}
