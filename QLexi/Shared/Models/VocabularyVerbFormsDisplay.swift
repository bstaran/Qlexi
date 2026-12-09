//
//  VocabularyVerbFormsDisplay.swift
//  QLexi
//

import Foundation

enum VocabularyVerbFormsDisplay {
    struct Segment: Equatable, Sendable {
        let label: String
        let value: String
    }

    static func segments(word: String, baseForm: String?, forms: String?) -> [Segment]? {
        guard let forms, !forms.isEmpty else { return nil }

        var past: String?
        var pastParticiple: String?

        for part in forms.components(separatedBy: ",") {
            let trimmed = part.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty,
                  let colon = trimmed.firstIndex(of: ":") else { continue }

            let label = String(trimmed[..<colon])
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            let value = String(trimmed[trimmed.index(after: colon)...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !value.isEmpty else { continue }

            if label == "past" {
                past = value
            } else if label == "p.p." || label == "past participle" || label == "pp" {
                pastParticiple = value
            }
        }

        guard past != nil || pastParticiple != nil else { return nil }

        let present: String
        if let baseForm, !baseForm.isEmpty {
            present = baseForm
        } else {
            present = word
        }

        var result = [Segment(label: "pres.", value: present)]
        if let past { result.append(Segment(label: "past", value: past)) }
        if let pastParticiple { result.append(Segment(label: "p.p.", value: pastParticiple)) }
        return result
    }

    static func line(word: String, baseForm: String?, forms: String?) -> String? {
        guard let segments = segments(word: word, baseForm: baseForm, forms: forms) else {
            return nil
        }
        return segments.map { "\($0.label) \($0.value)" }.joined(separator: " / ")
    }
}
