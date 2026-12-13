//
//  SettingsWorkspace.swift
//  QLexi
//
//  Settings detail pane hosted inside the centered in-app Settings modal.
//

import SwiftUI

/// Settings detail pane hosted inside SettingsModalView (not a separate Settings scene).
struct SettingsWorkspace: View {
    enum Category: String, CaseIterable, Hashable, Identifiable {
        case general
        case appearance
        case shortcuts
        case api

        var id: String { rawValue }

        var title: String {
            title(in: L10n.resolvedLanguage())
        }

        func title(in language: ResolvedAppLanguage) -> String {
            switch self {
            case .general:
                return language.text(ko: "일반", en: "General")
            case .appearance:
                return language.text(ko: "외관", en: "Appearance")
            case .shortcuts:
                return language.text(ko: "단축키", en: "Shortcuts")
            case .api:
                return language.text(ko: "API", en: "API")
            }
        }

        var subtitle: String {
            subtitle(in: L10n.resolvedLanguage())
        }

        func subtitle(in language: ResolvedAppLanguage) -> String {
            switch self {
            case .general:
                return language.text(
                    ko: "앱 동작, 빠른 실행 및 번역 언어를 설정합니다",
                    en: "App behavior, quick access, and translation languages"
                )
            case .appearance:
                return language.text(
                    ko: "테마, 강조 색상, 폰트 및 글자 크기를 설정합니다",
                    en: "Customize theme, accent color, font, and text size"
                )
            case .shortcuts:
                return language.text(
                    ko: "전역 키보드 단축키를 설정합니다",
                    en: "Customize global keyboard shortcuts"
                )
            case .api:
                return language.text(
                    ko: "AI 프로바이더, API 키 및 모델을 관리합니다",
                    en: "Manage AI providers, API keys, and models"
                )
            }
        }

        var systemImage: String {
            switch self {
            case .general: return "gearshape"
            case .appearance: return "paintbrush"
            case .shortcuts: return "keyboard"
            case .api: return "key"
            }
        }
    }

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @Binding var selectedCategory: Category
    var onClose: (() -> Void)?

    @State private var isCloseHovered = false

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            modalHeader

            Divider()

            detail(for: selectedCategory)
                .id(selectedCategory)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(AppMotion.opacityTransition)
                .animation(
                    AppMotion.sidebarAnimation(reduceMotion: accessibilityReduceMotion),
                    value: selectedCategory
                )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.stageBackground)
    }

    // MARK: - Header

    private var modalHeader: some View {
        HStack(alignment: .top, spacing: AppSpacing.medium) {
            VStack(alignment: .leading, spacing: AppSpacing.xSmall) {
                Text(selectedCategory.title(in: language))
                    .font(typography.workspaceTitle)
                    .foregroundStyle(theme.textPrimary)

                Text(selectedCategory.subtitle(in: language))
                    .font(typography.supporting)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let onClose {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(isCloseHovered ? theme.textPrimary : theme.textSecondary)
                        .frame(width: 28, height: 28)
                        .background(
                            isCloseHovered ? theme.hoverOverlay : .clear,
                            in: RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous))
                }
                .buttonStyle(.plain)
                .animation(AppMotion.feedbackAnimation, value: isCloseHovered)
                .onHover { isCloseHovered = $0 }
                .help(language.text(ko: "닫기 (Esc)", en: "Close (Esc)"))
                .accessibilityLabel(language.text(ko: "설정 닫기", en: "Close Settings"))
            }
        }
        .padding(.horizontal, AppSpacing.xLarge)
        .padding(.top, AppSpacing.large + 4)
        .padding(.bottom, AppSpacing.medium + 2)
        .background(theme.stageBackground)
    }

    // MARK: - Detail

    @ViewBuilder
    private func detail(for category: Category) -> some View {
        switch category {
        case .general:
            GeneralSettingsView { selectedCategory = .shortcuts }
        case .appearance:
            AppearanceSettingsView()
        case .shortcuts:
            ShortcutsSettingsView()
        case .api:
            APISettingsView()
        }
    }

    // MARK: - Version Info

    internal static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    internal static var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

/// Compatibility alias for existing call sites and design tests.
typealias SettingsView = SettingsWorkspace

// MARK: - Preview

#Preview("Dark") {
    SettingsWorkspace(selectedCategory: .constant(.general), onClose: {})
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    SettingsWorkspace(selectedCategory: .constant(.general), onClose: {})
        .withTheme()
        .preferredColorScheme(.light)
}
