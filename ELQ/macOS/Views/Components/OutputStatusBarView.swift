//
//  OutputStatusBarView.swift
//  ELQ
//

import SwiftUI

struct OutputStatusBarView: View {
    let aiProviderDisplayName: String
    let hasTranslation: Bool
    let isPlayingTranslation: Bool
    var onCopy: () -> Void
    var onSpeakTranslation: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            if hasTranslation {
                Text("Translated with \(aiProviderDisplayName)")
                    .font(AppTypography.metadata)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if hasTranslation {
                actionButtons
            }
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: 8) {
            Button(action: onCopy) {
                Image(systemName: "doc.on.doc")
                    .font(AppTypography.control)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.borderless)
            .help("Copy translation")
            .accessibilityLabel("Copy translation")

            Button(action: onSpeakTranslation) {
                Image(systemName: isPlayingTranslation ? "stop.fill" : "speaker.wave.2")
                    .font(AppTypography.control)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.borderless)
            .help(isPlayingTranslation ? "Stop speaking" : "Speak translation")
            .accessibilityLabel(isPlayingTranslation ? "Stop speaking" : "Speak translation")
        }
    }
}
