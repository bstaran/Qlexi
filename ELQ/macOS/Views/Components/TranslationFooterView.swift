//
//  TranslationFooterView.swift
//  ELQ
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

struct TranslationFooterView: View {
    @Environment(\.theme) private var theme
    @Environment(\.compactMode) private var compactMode
    @Binding var isSidebarOpen: Bool
    @Binding var sidebarTab: SidebarTab
    let inputText: String
    let isLoading: Bool
    var isStreaming: Bool = false
    var onTranslate: () -> Void
    var onCancel: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 16) {
                FooterTextButton(
                    icon: "clock.arrow.circlepath",
                    label: "History",
                    action: {
                        if isSidebarOpen && sidebarTab == .history {
                            isSidebarOpen = false
                        } else {
                            sidebarTab = .history
                            isSidebarOpen = true
                        }
                    }
                )
                FooterTextButton(
                    icon: "character.book.closed",
                    label: "Vocab",
                    action: {
                        if isSidebarOpen && sidebarTab == .vocabulary {
                            isSidebarOpen = false
                        } else {
                            sidebarTab = .vocabulary
                            isSidebarOpen = true
                        }
                    }
                )
            }

            Spacer()

            if isStreaming {
                Button(action: { onCancel?() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "stop.circle.fill")
                            .font(.system(size: 14))
                        Text("Stop")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                }
                .buttonStyle(GlassPrimaryButtonStyle(isDisabled: false))
                .help("Stop streaming")
            } else {
                Button(action: onTranslate) {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 14))
                        Text("Translate")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                }
                .buttonStyle(GlassPrimaryButtonStyle(isDisabled: inputText.isEmpty || isLoading))
                .disabled(inputText.isEmpty || isLoading)
                .keyboardShortcut(.return, modifiers: .command)
                .help("Translate (Cmd+Return)")
            }
        }
        .padding(.horizontal, compactMode ? 10 : 16)
        .padding(.vertical, compactMode ? 8 : 12)
        .overlay(Rectangle().fill(theme.borderColor).frame(height: 1), alignment: .top)
    }
}
