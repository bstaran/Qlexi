//
//  VocabularyVerbFormsDisplay.swift
//  ELQ
//

import Foundation

enum VocabularyVerbFormsDisplay {
    static func line(word: String, baseForm: String?, forms: String?) -> String? {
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

        var segments = ["pres. \(present)"]
        if let past { segments.append("past \(past)") }
        if let pastParticiple { segments.append("p.p. \(pastParticiple)") }
        return segments.joined(separator: " / ")
    }
}
