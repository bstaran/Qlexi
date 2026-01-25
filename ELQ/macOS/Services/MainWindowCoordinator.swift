import Foundation
import SwiftUI

@Observable
final class MainWindowCoordinator {
    enum PendingAction: Equatable {
        case translate(text: String)
    }

    var pendingAction: PendingAction?

    func requestTranslate(text: String) {
        pendingAction = .translate(text: text)
    }

    func consumePendingAction() -> PendingAction? {
        let action = pendingAction
        pendingAction = nil
        return action
    }
}
