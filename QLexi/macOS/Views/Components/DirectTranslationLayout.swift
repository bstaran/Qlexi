import CoreGraphics

internal enum DirectTranslationLayout {
    internal static let width: CGFloat = AppLayout.hudWidth
    internal static let minimumHeight: CGFloat = 96
    internal static let maximumHeight: CGFloat = 340
    internal static let actionSize: CGFloat = AppLayout.controlMedium
    internal static let contentPadding: CGFloat = AppSpacing.medium
    internal static let contentSpacing: CGFloat = AppSpacing.small
}

internal enum DirectTranslationPanelLayout {
    private static let cursorOffset: CGFloat = 16
    private static let edgeInset: CGFloat = 4

    internal static func panelHeight(forContentHeight contentHeight: CGFloat) -> CGFloat {
        let measuredHeight = contentHeight
            + (DirectTranslationLayout.contentPadding * 2)
            + DirectTranslationLayout.contentSpacing
            + DirectTranslationLayout.actionSize

        return resolvedPanelHeight(for: measuredHeight)
    }

    internal static func frame(
        cursorLocation: CGPoint,
        measuredPanelHeight: CGFloat,
        visibleFrame: CGRect
    ) -> CGRect {
        let availableWidth = max(0, visibleFrame.width - (edgeInset * 2))
        let availableHeight = max(0, visibleFrame.height - (edgeInset * 2))
        let width = min(DirectTranslationLayout.width, availableWidth)
        let height = min(resolvedPanelHeight(for: measuredPanelHeight), availableHeight)

        let minimumX = visibleFrame.minX + edgeInset
        let maximumX = visibleFrame.maxX - edgeInset - width
        let preferredRightX = cursorLocation.x + cursorOffset
        let preferredLeftX = cursorLocation.x - cursorOffset - width
        let xCandidate = preferredRightX + width <= visibleFrame.maxX - edgeInset
            ? preferredRightX
            : preferredLeftX
        let x = clamped(xCandidate, minimum: minimumX, maximum: maximumX)

        let minimumY = visibleFrame.minY + edgeInset
        let maximumY = visibleFrame.maxY - edgeInset - height
        let maximumPlacementHeight = min(
            DirectTranslationLayout.maximumHeight,
            availableHeight
        )
        let spaceBelowCursor = max(
            0,
            cursorLocation.y - cursorOffset - minimumY
        )
        let spaceAboveCursor = max(
            0,
            visibleFrame.maxY - edgeInset - cursorLocation.y - cursorOffset
        )
        let shouldPlaceBelow: Bool
        if spaceBelowCursor >= maximumPlacementHeight {
            shouldPlaceBelow = true
        } else if spaceAboveCursor >= maximumPlacementHeight {
            shouldPlaceBelow = false
        } else {
            shouldPlaceBelow = spaceBelowCursor > spaceAboveCursor
        }
        let preferredBelowY = cursorLocation.y - cursorOffset - height
        let preferredAboveY = cursorLocation.y + cursorOffset
        let yCandidate = shouldPlaceBelow ? preferredBelowY : preferredAboveY
        let y = clamped(yCandidate, minimum: minimumY, maximum: maximumY)

        return CGRect(x: x, y: y, width: width, height: height)
    }

    internal static func pinnedFrame(
        currentFrame: CGRect,
        measuredPanelHeight: CGFloat,
        visibleFrame: CGRect
    ) -> CGRect {
        let availableWidth = max(0, visibleFrame.width - (edgeInset * 2))
        let availableHeight = max(0, visibleFrame.height - (edgeInset * 2))
        let width = min(DirectTranslationLayout.width, availableWidth)
        let height = min(resolvedPanelHeight(for: measuredPanelHeight), availableHeight)

        let minimumX = visibleFrame.minX + edgeInset
        let maximumX = visibleFrame.maxX - edgeInset - width
        let x = clamped(currentFrame.minX, minimum: minimumX, maximum: maximumX)

        let minimumY = visibleFrame.minY + edgeInset
        let minimumTop = minimumY + height
        let maximumTop = visibleFrame.maxY - edgeInset
        let top = clamped(currentFrame.maxY, minimum: minimumTop, maximum: maximumTop)

        return CGRect(x: x, y: top - height, width: width, height: height)
    }

    internal static func resolvedPanelHeight(for measuredHeight: CGFloat) -> CGFloat {
        guard measuredHeight.isFinite else {
            return DirectTranslationLayout.minimumHeight
        }

        return min(
            max(measuredHeight, DirectTranslationLayout.minimumHeight),
            DirectTranslationLayout.maximumHeight
        )
    }

    private static func clamped(_ value: CGFloat, minimum: CGFloat, maximum: CGFloat) -> CGFloat {
        guard maximum >= minimum else { return minimum }
        return min(max(value, minimum), maximum)
    }
}
