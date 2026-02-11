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
    @Environment(\.theme) private var theme
    @Binding var sourceLanguage: String
    @Binding var targetLanguage: String
    @Binding var isSidebarOpen: Bool
    let trafficLightEndX: CGFloat
    let trafficLightMidY: CGFloat
    let headerHeight: CGFloat
    let headerSpacing: CGFloat
    var onOpenSettings: () -> Void

    var body: some View {
        HStack(spacing: headerSpacing) {
            Button(action: { isSidebarOpen.toggle() }) {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(isSidebarOpen ? theme.primaryColor : theme.textTertiary)
            }
            .buttonStyle(.plain)
            .help("Toggle Sidebar")

            HStack(spacing: 16) {
                LanguageMenuButton(
                    options: LanguageConstants.sourceOptions,
                    selection: $sourceLanguage,
                    isPrimary: false
                )

                Button(action: swapLanguages) {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 12))
                        .foregroundColor(theme.textTertiary)
                        .frame(width: 24, height: 24)
                        .background(theme.buttonSecondaryBackground.opacity(0.5))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .help("Swap languages")

                LanguageMenuButton(
                    options: LanguageConstants.targetOptions,
                    selection: $targetLanguage,
                    isPrimary: true
                )
            }

            Spacer()

            HeaderIconButton(icon: "gear", action: onOpenSettings)
                .help("Settings")
        }
        .padding(.leading, trafficLightEndX + headerSpacing)
        .padding(.trailing, 16)
        .frame(height: max(headerHeight, 2 * trafficLightMidY))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.clear)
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

    @State private var isMenuPresented = false
    @State private var isHovered = false
    @State private var hoveredOptionID: String?

    var body: some View {
        Button(action: { isMenuPresented.toggle() }) {
            HStack(spacing: 4) {
                Text(currentLabel)
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.5)
                    .foregroundColor(isPrimary ? theme.primaryColor : theme.textSecondary)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundColor(isPrimary ? theme.primaryColor : theme.textTertiary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isHovered ? theme.buttonSecondaryHover : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
        .popover(isPresented: $isMenuPresented, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(options) { option in
                    Button(action: {
                        selection = option.id
                        isMenuPresented = false
                    }) {
                        HStack(spacing: 8) {
                            Text(option.displayLabel(showFlag: showLanguageFlags))
                                .font(.system(size: 12, weight: option.id == selection ? .semibold : .regular))
                                .foregroundColor(theme.textPrimary)
                            Spacer(minLength: 8)
                            if option.id == selection {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(theme.primaryColor)
                            }
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(hoveredOptionID == option.id ? theme.buttonSecondaryHover : Color.clear)
                        .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                    .onHover { hovering in
                        hoveredOptionID = hovering ? option.id : nil
                    }
                }
            }
            .padding(8)
            .frame(minWidth: 180)
            .background(theme.glassPanelBackground)
        }
    }

    // MARK: - Private Properties

    private var currentLabel: String {
        guard let option = options.first(where: { $0.id == selection }) else { return "SELECT" }
        if showLanguageFlags && !option.flag.isEmpty {
            return "\(option.flag) \(option.shortLabel.uppercased())"
        }
        return option.shortLabel.uppercased()
    }
}
