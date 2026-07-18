//
//  WordMeaningLookup.swift
//  ELQ
//

import Foundation

// MARK: - Word Meaning Lookup

/// Word Meaning 조회: 프롬프트 → AI 호출 → JSON 파싱 → 표시 세그먼트.
enum WordMeaningLookup {
    static func lookup(
        word: String,
        sentence: String,
        using service: any AIService
    ) async throws -> WordMeaningInfo {
        let response = try await service.chat(messages: [
            Message(role: .user, content: prompt(word: word, sentence: sentence))
        ])
        return parse(response)
    }

    static func prompt(word: String, sentence: String) -> String {
        """
        다음 문장에서 '\(word)'에 대해 JSON으로 답해주세요.
        문장: "\(sentence)"

        반드시 아래 JSON 형식만 출력하세요 (다른 텍스트 없이 JSON만):
        {
          "meaning": "단어의 기본 뜻 (간결하게)",
          "usage": "이 단어가 문장에서 어떤 의미로 사용되었는지 간결하게 설명 (1-2문장)",
          "forms": "영어 동사/형용사의 활용형만. 반드시 'past: went, p.p.: gone' 형태로 라벨을 포함. 원형 자체는 포함하지 마세요. 해당 없으면 null",
          "baseForm": "활용형인 경우 원형 단어. 원형 그대로면 null"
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
