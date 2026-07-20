import CoreGraphics
import Foundation

enum SidebarPresentation: String, Equatable, CaseIterable {
    case expanded
    case iconOnly

    var width: CGFloat {
        switch self {
        case .expanded: return 200
        case .iconOnly: return 64
        }
    }

    mutating func toggle() {
        self = self == .expanded ? .iconOnly : .expanded
    }
}
