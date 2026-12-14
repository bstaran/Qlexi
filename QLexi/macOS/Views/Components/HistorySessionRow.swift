import SwiftUI

// MARK: - History Session Row

internal struct HistorySessionRow: View {
    internal let session: TranslationSession
    internal let isSelected: Bool
    internal let onSelect: () -> Void
    internal let onToggleFavorite: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false
    @FocusState private var isFavoriteFocused: Bool

    private static let koreanTimeFormatter: DateFormatter = makeTimeFormatter(localeIdentifier: "ko_KR")
    private static let englishTimeFormatter: DateFormatter = makeTimeFormatter(localeIdentifier: "en_US")

    internal var body: some View {
        let rawUserMessage = session.messages.first { $0.role == .user }?.content ?? ""
        let rawAssistantMessage = session.messages.first { $0.role == .assistant }?.content ?? ""
        let userMessage = rawUserMessage.isEmpty ? session.title : rawUserMessage
        let assistantMessage = rawAssistantMessage.isEmpty
            ? language.text(ko: "번역 결과 없음", en: "No translation available")
            : rawAssistantMessage
        let favoriteActionTitle = session.isFavorite
            ? language.text(ko: "즐겨찾기 해제", en: "Remove from favorites")
            : language.text(ko: "즐겨찾기", en: "Add to favorites")
        let showsFavoriteButton = session.isFavorite || isHovered || isSelected || isFavoriteFocused

        VStack(alignment: .leading, spacing: AppSpacing.xSmall) {
            VStack(alignment: .leading, spacing: AppSpacing.xSmall) {
                HStack(alignment: .firstTextBaseline, spacing: AppSpacing.small) {
                    Text(userMessage)
                        .font(typography.body)
                        .foregroundStyle(theme.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Spacer(minLength: AppSpacing.small)

                    Text(Self.formatTime(session.createdAt, in: language))
                        .font(typography.metadata)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize()
                }

                if !rawAssistantMessage.isEmpty {
                    Text(rawAssistantMessage)
                        .font(typography.body)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                language.text(
                    ko: "원문: \(userMessage). 번역: \(assistantMessage)",
                    en: "Original: \(userMessage). Translation: \(assistantMessage)"
                )
            )
            .accessibilityHint(
                language.text(
                    ko: "번역 화면에서 이 기록을 불러옵니다",
                    en: "Loads this translation in the Translate workspace"
                )
            )
            .accessibilityAction {
                onSelect()
            }
            .accessibilityAction(named: favoriteActionTitle) {
                onToggleFavorite()
            }

            HStack(spacing: AppSpacing.small) {
                Tag("\(session.sourceLanguage.uppercased()) → \(session.targetLanguage.uppercased())")

                Spacer(minLength: AppSpacing.small)

                IconButton(
                    session.isFavorite ? "star.fill" : "star",
                    help: favoriteActionTitle,
                    size: .small,
                    isOn: session.isFavorite,
                    emphasis: .favorite,
                    action: onToggleFavorite
                )
                .focused($isFavoriteFocused)
                .opacity(showsFavoriteButton ? 1 : 0)
                .allowsHitTesting(showsFavoriteButton)
                .accessibilityHidden(!showsFavoriteButton)
            }
        }
        .padding(AppSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            isHovered ? theme.hoverOverlay : Color.clear,
            in: AppRadius.shape(AppRadius.small)
        )
        .contentShape(AppRadius.shape(AppRadius.small))
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
        .onHover { isHovered = $0 }
    }

    internal static func formatTime(
        _ date: Date,
        in language: ResolvedAppLanguage,
        timeZone: TimeZone = .current
    ) -> String {
        let formatter = language == .korean ? koreanTimeFormatter : englishTimeFormatter
        if formatter.timeZone != timeZone {
            let scoped = makeTimeFormatter(
                localeIdentifier: language == .korean ? "ko_KR" : "en_US",
                timeZone: timeZone
            )
            return scoped.string(from: date)
        }
        return formatter.string(from: date)
    }

    private static func makeTimeFormatter(
        localeIdentifier: String,
        timeZone: TimeZone = .current
    ) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: localeIdentifier)
        formatter.timeZone = timeZone
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }
}
