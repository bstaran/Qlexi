import SwiftUI

/// Owns Translation Session UI state (input, Word Meaning, insights, languages).
@MainActor
@Observable
final class TranslationSessionWorkspace {
    // MARK: - Properties

    var viewModel: ChatViewModel
    var inputText = ""
    var isAddingWord = false
    var addedWordFeedback: String?
    var sessionRestoreFeedback: String?
    var selectedWordForSave: String?
    var selectedWordMeaning: WordMeaningInfo?
    var isLookingUpWord = false
    var isInsightsPresented = false

    // MARK: - Initialization

    init() {
        self.viewModel = ChatViewModel()
    }

    init(viewModel: ChatViewModel) {
        self.viewModel = viewModel
    }

    // MARK: - Actions

    func prepareForNewTranslation() {
        selectedWordForSave = nil
        selectedWordMeaning = nil
        isLookingUpWord = false
    }

    func translate() {
        prepareForNewTranslation()
        viewModel.translate(text: inputText)
    }

    func loadSession(_ session: TranslationSession) {
        prepareForNewTranslation()
        viewModel.loadSession(session)
        inputText = viewModel.lastOriginalText ?? ""
    }

    func clearConversation() {
        viewModel.clearHistory()
        inputText = ""
    }

    /// Apply a pending request or completed Translation Session from the main-window coordinator seam.
    @discardableResult
    func consumePendingTranslate(from coordinator: MainWindowCoordinator) -> Bool {
        guard let entry = coordinator.consumePendingTranslationEntry() else { return false }

        switch entry {
        case let .request(text):
            inputText = text
            translate()
        case let .completed(session):
            loadSession(session)
        }
        return true
    }
}
