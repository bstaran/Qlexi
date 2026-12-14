import CoreGraphics
import Foundation

enum SidebarPresentation: String, Equatable, CaseIterable {
    case expanded
    case iconOnly

    var width: CGFloat {
        switch self {
        case .expanded: return AppLayout.sidebarExpanded
        case .iconOnly: return AppLayout.sidebarIconOnly
        }
    }

    mutating func toggle() {
        self = self == .expanded ? .iconOnly : .expanded
    }
}
