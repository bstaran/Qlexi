//
//  TranslationHeaderView.swift
//  ELQ
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

// MARK: - Language Option Model
struct LanguageOption: Identifiable {
    let id: String
    let label: String
    let shortLabel: String
    let flag: String

    init(id: String, label: String, shortLabel: String? = nil, flag: String = "") {
        self.id = id
        self.label = label
        self.shortLabel = shortLabel ?? label
        self.flag = flag
    }

    func displayLabel(showFlag: Bool) -> String {
        if showFlag && !flag.isEmpty {
            return "\(flag) \(label)"
        }
        return label
    }
}

// MARK: - Language Constants
enum LanguageConstants {
    static let sourceOptions: [LanguageOption] = [
        LanguageOption(id: "auto", label: "Auto Detect", shortLabel: "Auto", flag: "\u{1F310}"),
        LanguageOption(id: "ko", label: "Korean", shortLabel: "Korean", flag: "\u{1F1F0}\u{1F1F7}"),
        LanguageOption(id: "en", label: "English", shortLabel: "English", flag: "\u{1F1FA}\u{1F1F8}"),
        LanguageOption(id: "ja", label: "Japanese", shortLabel: "Japanese", flag: "\u{1F1EF}\u{1F1F5}"),
        LanguageOption(id: "zh-Hans", label: "Chinese (Simplified)", shortLabel: "Chinese", flag: "\u{1F1E8}\u{1F1F3}"),
        LanguageOption(id: "es", label: "Spanish", shortLabel: "Spanish", flag: "\u{1F1EA}\u{1F1F8}"),
        LanguageOption(id: "fr", label: "French", shortLabel: "French", flag: "\u{1F1EB}\u{1F1F7}"),
        LanguageOption(id: "de", label: "German", shortLabel: "German", flag: "\u{1F1E9}\u{1F1EA}")
    ]

    static let targetOptions: [LanguageOption] = [
        LanguageOption(id: "ko", label: "Korean", shortLabel: "Korean", flag: "\u{1F1F0}\u{1F1F7}"),
        LanguageOption(id: "en", label: "English", shortLabel: "English", flag: "\u{1F1FA}\u{1F1F8}"),
        LanguageOption(id: "ja", label: "Japanese", shortLabel: "Japanese", flag: "\u{1F1EF}\u{1F1F5}"),
        LanguageOption(id: "zh-Hans", label: "Chinese (Simplified)", shortLabel: "Chinese", flag: "\u{1F1E8}\u{1F1F3}"),
        LanguageOption(id: "es", label: "Spanish", shortLabel: "Spanish", flag: "\u{1F1EA}\u{1F1F8}"),
        LanguageOption(id: "fr", label: "French", shortLabel: "French", flag: "\u{1F1EB}\u{1F1F7}"),
        LanguageOption(id: "de", label: "German", shortLabel: "German", flag: "\u{1F1E9}\u{1F1EA}")
    ]

    static let directTranslationOptions: [LanguageOption] = targetOptions
}

// MARK: - Translation Header View
struct TranslationHeaderView: View {
    @Binding var sourceLanguage: String
    @Binding var targetLanguage: String
    @Binding var isInsightsPresented: Bool
    let headerHeight: CGFloat

    var body: some View {
        WorkspaceHeader(height: headerHeight) {
            HStack(spacing: 10) {
                LanguageMenuButton(
                    options: LanguageConstants.sourceOptions,
                    selection: $sourceLanguage,
                    isPrimary: false
                )

                Button(action: swapLanguages) {
                    Image(systemName: "arrow.left.arrow.right")
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.borderless)
                .help("Swap languages")
                .accessibilityLabel("Swap languages")
                .disabled(sourceLanguage == "auto")

                LanguageMenuButton(
                    options: LanguageConstants.targetOptions,
                    selection: $targetLanguage,
                    isPrimary: true
                )
            }
        } trailing: {
            Button {
                isInsightsPresented.toggle()
            } label: {
                Label("AI Insights", systemImage: "sidebar.right")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("AI Insights")
            .accessibilityValue(isInsightsPresented ? "Shown" : "Hidden")
            .help(isInsightsPresented ? "Hide AI Insights" : "Show AI Insights")
        }
    }

    // MARK: - Private Methods

    private func swapLanguages() {
        guard sourceLanguage != "auto" else { return }
        let temp = sourceLanguage
        sourceLanguage = targetLanguage
        targetLanguage = temp
    }
}

// MARK: - Language Menu Button
struct LanguageMenuButton: View {
    @Environment(\.theme) private var theme
    @AppStorage("showLanguageFlags") private var showLanguageFlags = true
    let options: [LanguageOption]
    @Binding var selection: String
    let isPrimary: Bool

    @State private var isHovered = false

    var body: some View {
        Menu {
            ForEach(options) { option in
                Button {
                    selection = option.id
                } label: {
                    if option.id == selection {
                        Label(option.displayLabel(showFlag: showLanguageFlags), systemImage: "checkmark")
                    } else {
                        Text(option.displayLabel(showFlag: showLanguageFlags))
                    }
                }
            }
        } label: {
            HStack(spacing: AppSpacing.xSmall) {
                Text(currentLabel)
                    .font(AppTypography.control)
                    .tracking(0.5)
                    .foregroundColor(isPrimary ? theme.primaryColor : theme.textSecondary)
                Image(systemName: "chevron.down")
                    .font(.caption)
                    .foregroundColor(isPrimary ? theme.primaryColor : theme.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, AppSpacing.small)
            .padding(.vertical, AppSpacing.xSmall)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isHovered ? theme.buttonSecondaryHover : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
        .onHover { hovering in
            isHovered = hovering
        }
    }

    // MARK: - Private Properties

    private var accessibilityLabel: String {
        isPrimary ? "Target language" : "Source language"
    }

    private var accessibilityValue: String {
        options.first { $0.id == selection }?.label ?? "Not selected"
    }

    private var currentLabel: String {
        guard let option = options.first(where: { $0.id == selection }) else { return "SELECT" }
        if showLanguageFlags && !option.flag.isEmpty {
            return "\(option.flag) \(option.shortLabel.uppercased())"
        }
        return option.shortLabel.uppercased()
    }
}

// MARK: - Preview

#Preview("Dark") {
    TranslationHeaderView(
        sourceLanguage: .constant("auto"),
        targetLanguage: .constant("ko"),
        isInsightsPresented: .constant(false),
        headerHeight: 44
    )
    .frame(width: 360, height: 60)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    TranslationHeaderView(
        sourceLanguage: .constant("auto"),
        targetLanguage: .constant("ko"),
        isInsightsPresented: .constant(false),
        headerHeight: 44
    )
    .frame(width: 360, height: 60)
    .withTheme()
    .preferredColorScheme(.light)
}
