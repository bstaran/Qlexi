//
//  WordMeaningFloatingWindow.swift
//  QLexi
//

import AppKit
import SwiftUI

// MARK: - Word Meaning Panel Window

final class WordMeaningPanelWindow: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

// MARK: - Layout

enum WordMeaningWindowLayout {
    static let width: CGFloat = 280
    static let minimumHeight: CGFloat = 72
    static let maximumHeight: CGFloat = 320
    static let cursorOffset: CGFloat = 14
    static let edgeInset: CGFloat = 4

    /// 클릭 지점 근처에 창을 배치한다. 우하단 우선, 공간이 부족하면 좌/상으로 전환하고 화면 안으로 클램프한다.
    static func frame(
        near location: CGPoint,
        measuredHeight: CGFloat,
        visibleFrame: CGRect
    ) -> CGRect {
        let height = min(max(measuredHeight, minimumHeight), maximumHeight)
        let size = CGSize(width: min(width, visibleFrame.width - edgeInset * 2), height: height)

        let preferredX = location.x + cursorOffset
        let maximumX = visibleFrame.maxX - edgeInset - size.width
        let minimumX = visibleFrame.minX + edgeInset
        let xCandidate = preferredX + size.width <= visibleFrame.maxX - edgeInset
            ? preferredX
            : location.x - cursorOffset - size.width
        let x = max(minimumX, min(xCandidate, maximumX))

        let preferredY = location.y - cursorOffset - size.height
        let maximumY = visibleFrame.maxY - edgeInset - size.height
        let minimumY = visibleFrame.minY + edgeInset
        let yCandidate = preferredY >= minimumY
            ? preferredY
            : location.y + cursorOffset
        let y = max(minimumY, min(yCandidate, maximumY))

        return CGRect(origin: CGPoint(x: x, y: y), size: size)
    }
}

// MARK: - Content View

struct WordMeaningWindowContentView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    var viewModel: DirectTranslationViewModel
    var onSave: () -> Void
    var onOpenVocab: () -> Void
    var onEmptyState: () -> Void
    var onContentSizeChange: (CGFloat) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            if let word = viewModel.selectedWordForSave {
                WordMeaningPanelView(
                    word: word,
                    selectedWordMeaning: viewModel.selectedWordMeaning,
                    isLookingUpWord: viewModel.isLookingUpWord,
                    isAddingWord: viewModel.isAddingWord,
                    isSavedWord: viewModel.vocabularyViewModel.savedWordTexts.contains(word.lowercased()),
                    sourceLanguage: viewModel.lastResolvedSourceLanguage,
                    onSave: onSave,
                    onOpenVocab: onOpenVocab
                )
            }

            if let feedback = viewModel.addedWordFeedback {
                feedbackRow(feedback)
            }

            if viewModel.selectedWordForSave == nil && viewModel.addedWordFeedback == nil {
                Color.clear.frame(height: 0)
            }
        }
        .padding(AppSpacing.medium)
        .frame(width: WordMeaningWindowLayout.width)
        .background(windowBackground)
        .clipShape(RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous)
                .stroke(theme.borderColor, lineWidth: 1)
        )
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
        } action: { height in
            onContentSizeChange(height)
        }
        .onChange(of: viewModel.selectedWordForSave) { _, newValue in
            // 재번역 리셋 등으로 선택이 사라졌고 피드백도 없으면 창을 닫도록 요청한다.
            if newValue == nil && viewModel.addedWordFeedback == nil {
                onEmptyState()
            }
        }
    }

    private var windowBackground: some View {
        ZStack {
            VisualEffectView(material: .popover, blendingMode: .behindWindow)
            theme.glassPanelBackground.opacity(0.92)
        }
    }

    private func feedbackRow(_ feedback: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark.circle.fill")
                .font(typography.metadata)
                .foregroundStyle(theme.statusSuccess)
            Text(feedback)
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)
        }
        .transition(AppMotion.opacityTransition)
    }
}

// MARK: - Window Controller

/// 단어 뜻 조회 결과를 HUD와 분리된 플로팅 창으로 표시하는 컨트롤러.
@MainActor
final class WordMeaningWindowController {
    private var panel: WordMeaningPanelWindow?
    private var anchorLocation: CGPoint?

    internal var isShowing: Bool { panel != nil }

    internal func contains(screenPoint: NSPoint) -> Bool {
        panel?.frame.contains(screenPoint) ?? false
    }

    internal func show(
        viewModel: DirectTranslationViewModel,
        near location: CGPoint,
        onSave: @escaping () -> Void,
        onOpenVocab: @escaping () -> Void,
        onEmptyState: @escaping () -> Void
    ) {
        anchorLocation = location

        let content = WordMeaningWindowContentView(
            viewModel: viewModel,
            onSave: onSave,
            onOpenVocab: onOpenVocab,
            onEmptyState: onEmptyState
        ) { [weak self] height in
            self?.applyContentHeight(height)
        }
        .withTheme()

        if let panel {
            panel.contentViewController = NSHostingController(rootView: content)
            position(panel)
            panel.orderFrontRegardless()
            return
        }

        let newPanel = makePanel(content: content)
        panel = newPanel
        position(newPanel)
        newPanel.orderFrontRegardless()
    }

    internal func dismiss() {
        guard let panel else { return }
        panel.orderOut(nil)
        self.panel = nil
        anchorLocation = nil
    }

    // MARK: Private

    private func makePanel(content: some View) -> WordMeaningPanelWindow {
        let panel = WordMeaningPanelWindow(
            contentRect: NSRect(
                x: 0,
                y: 0,
                width: WordMeaningWindowLayout.width,
                height: WordMeaningWindowLayout.minimumHeight
            ),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .screenSaver
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isMovableByWindowBackground = false
        panel.contentViewController = NSHostingController(rootView: content)

        return panel
    }

    private func position(_ panel: NSPanel, measuredHeightOverride: CGFloat? = nil) {
        guard let anchor = anchorLocation else { return }
        let screen = NSScreen.screens.first { $0.frame.contains(anchor) } ?? NSScreen.main
        guard let visibleFrame = screen?.visibleFrame else { return }

        let frame = WordMeaningWindowLayout.frame(
            near: anchor,
            measuredHeight: measuredHeightOverride ?? panel.frame.height,
            visibleFrame: visibleFrame
        )
        guard panel.frame != frame else { return }
        panel.setFrame(frame, display: true)
    }

    private func applyContentHeight(_ height: CGFloat) {
        guard let panel else { return }
        position(panel, measuredHeightOverride: height)
    }
}
