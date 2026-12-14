import SwiftUI

// MARK: - Vocabulary Word Row

internal struct VocabularyWordRow: View {
    internal let word: VocabularyWord
    internal let isExpanded: Bool
    internal let onToggleExpand: () -> Void
    internal let onToggleStatus: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false
    @FocusState private var isRowFocused: Bool
    @FocusState private var isActionFocused: Bool

    internal var body: some View {
        let meaning = word.resolvedMeaning
        let nextStatusTitle = language.text(
            ko: "\(word.status.next.displayName(in: language)) 상태로 변경",
            en: "Mark as \(word.status.next.displayName(in: language))"
        )
        let expandActionTitle = isExpanded
            ? language.text(ko: "상세 숨기기", en: "Hide details")
            : language.text(ko: "상세 보기", en: "Show details")
        let rowAccessibilityLabel = meaning.isEmpty ? word.word : "\(word.word), \(meaning)"
        let showsNextStatusButton = isHovered || isRowFocused || isActionFocused || isExpanded
        let shape = AppRadius.shape(AppRadius.small)

        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Button(action: onToggleExpand) {
                    VStack(alignment: .leading, spacing: AppSpacing.xSmall) {
                        HStack(alignment: .center, spacing: AppSpacing.small) {
                            Text(word.word)
                                .font(typography.sectionTitle)
                                .foregroundStyle(theme.textPrimary)
                                .lineLimit(1)

                            Spacer(minLength: AppSpacing.small)

                            Tag(word.sourceLanguage.uppercased())
                                .padding(.trailing, AppLayout.controlSmall + AppSpacing.small)
                        }

                        if !meaning.isEmpty {
                            Text(meaning)
                                .font(typography.body)
                                .foregroundStyle(theme.textSecondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .focused($isRowFocused)
                .accessibilityLabel(rowAccessibilityLabel)
                .accessibilityValue(
                    isExpanded
                        ? language.text(ko: "펼침", en: "Expanded")
                        : language.text(ko: "접힘", en: "Collapsed")
                )
                .accessibilityHint(
                    language.text(
                        ko: "문장과 용법 보기/숨기기",
                        en: "Show or hide example sentence and usage"
                    )
                )
                .accessibilityAction(named: expandActionTitle) {
                    onToggleExpand()
                }
                .accessibilityAction(named: nextStatusTitle) {
                    onToggleStatus()
                }

                IconButton(
                    word.status.next.iconName,
                    help: nextStatusTitle,
                    size: .small,
                    action: onToggleStatus
                )
                .focused($isActionFocused)
                .opacity(showsNextStatusButton ? 1 : 0)
                .allowsHitTesting(showsNextStatusButton)
                .accessibilityHidden(!showsNextStatusButton)
            }

            if isExpanded {
                expandedDetails
                    .padding(.top, AppSpacing.small)
            }
        }
        .padding(AppSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(rowBackground, in: shape)
        .overlay {
            if isRowFocused {
                shape.stroke(theme.brandPrimary, lineWidth: AppStroke.focus)
            }
        }
        .onHover { isHovered = $0 }
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
        .animation(reduceMotion ? nil : AppMotion.stateChangeAnimation, value: isExpanded)
    }

    // MARK: - Subviews

    private var rowBackground: Color {
        if isExpanded {
            return theme.surfaceMuted
        }
        return isHovered ? theme.hoverOverlay : Color.clear
    }

    private var expandedDetails: some View {
        let usage = word.resolvedUsage
        let sentence = word.originalSentence.trimmingCharacters(in: .whitespacesAndNewlines)

        return VStack(alignment: .leading, spacing: AppSpacing.small) {
            if !sentence.isEmpty || !usage.isEmpty {
                LabeledTextStack {
                    if !sentence.isEmpty {
                        LabeledText(
                            language.text(ko: "원문", en: "Original"),
                            word.originalSentence,
                            emphasis: .quiet,
                            lineLimit: 2
                        )
                    }

                    if !usage.isEmpty {
                        LabeledText(
                            language.text(ko: "용법", en: "Usage"),
                            usage,
                            lineLimit: 3
                        )
                    }
                }
            }

            if let segments = VocabularyVerbFormsDisplay.segments(
                word: word.word,
                baseForm: word.baseForm,
                forms: word.forms
            ) {
                TagFlow(segments, id: \.label) { segment in
                    Tag(segment.label, value: segment.value)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(
                    segments.map { "\($0.label) \($0.value)" }.joined(separator: ", ")
                )
            }
        }
    }
}
