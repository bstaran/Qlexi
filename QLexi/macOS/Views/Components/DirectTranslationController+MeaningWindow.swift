//
//  DirectTranslationController+MeaningWindow.swift
//  QLexi
//

import AppKit

/// HUD 원문 단어 클릭을 별도 플로팅 창(뜻 조회)으로 중개하는 로직.
@MainActor
extension DirectTranslationController {
    /// 열려 있는 단어 뜻 플로팅 창과 자동 닫힘 타이머를 정리한다.
    func dismissMeaningWindow() {
        meaningAutoCloseTask?.cancel()
        meaningAutoCloseTask = nil
        meaningWindowController.dismiss()
    }

    /// 원문 단어 클릭을 처리한다. 같은 단어 재클릭이면 창을 닫고, 새 단어면 창을 띄운다.
    func handleWordTap(_ word: String) {
        guard let viewModel else { return }

        meaningAutoCloseTask?.cancel()

        if viewModel.selectedWordForSave == word {
            viewModel.selectWord(word) // 선택 해제 → 창 닫기
            meaningWindowController.dismiss()
            return
        }

        viewModel.selectWord(word)
        openMeaningWindow(for: word)
    }

    private func openMeaningWindow(for word: String) {
        guard let viewModel else { return }
        meaningWindowController.show(
            viewModel: viewModel,
            near: NSEvent.mouseLocation,
            onSave: { [weak self] in
                self?.saveSelectedWordFromMeaningWindow()
            },
            onOpenVocab: { [weak self] in
                guard let self else { return }
                self.dismiss()
                self.openVocabularyHandler?(word)
            },
            onEmptyState: { [weak self] in
                self?.meaningWindowController.dismiss()
            }
        )
    }

    private func saveSelectedWordFromMeaningWindow() {
        viewModel?.saveSelectedWord()
        // 저장 피드백을 확인할 시간을 준 뒤 창을 닫는다.
        meaningAutoCloseTask?.cancel()
        meaningAutoCloseTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.8))
            guard !Task.isCancelled else { return }
            self?.meaningWindowController.dismiss()
        }
    }
}
