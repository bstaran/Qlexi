import AppKit
import CoreGraphics
import SwiftUI

// MARK: - Screen Capture Selection Style

internal enum ScreenCaptureSelectionStyle {
    /// Fixed Teal derived from `AppAccentColor.teal`, independent of user accent color.
    internal static let strokeColor: NSColor = NSColor(AppAccentColor.teal.color)
    /// Derived from `SystemThemeColors().captureFill` (Teal 12%) as single source of truth.
    internal static let fillColor: NSColor = NSColor(SystemThemeColors().captureFill)
    internal static var fillAlpha: CGFloat {
        fillColor.usingColorSpace(.sRGB)?.alphaComponent ?? 0.12
    }
    internal static let lineWidth: CGFloat = AppStroke.hairline
    internal static let strokeInset: CGFloat = AppStroke.hairline / 2

    internal static let labelFontSize: CGFloat = ThemeTypography().pointSize(for: .metadataStrong)
    internal static let labelFont: NSFont = NSFont.monospacedSystemFont(
        ofSize: labelFontSize,
        weight: .semibold
    )
    internal static let labelTextColor: NSColor = NSColor(SystemThemeColors().textOnAccent)
    internal static let labelBackgroundColor: NSColor = NSColor(
        SystemThemeColors().captureLabelBackground
    )
    internal static let labelCornerRadius: CGFloat = AppRadius.xSmall
    internal static let labelOffset: CGFloat = AppSpacing.xSmall
    internal static let labelHorizontalPadding: CGFloat = AppSpacing.xSmall
    internal static let labelVerticalPadding: CGFloat = AppSpacing.xxSmall

    internal static func drawSelection(
        _ selectionRect: CGRect,
        in bounds: CGRect,
        context: CGContext
    ) {
        context.setFillColor(fillColor.cgColor)
        context.fill(selectionRect)

        context.setStrokeColor(strokeColor.cgColor)
        context.setLineWidth(lineWidth)
        context.stroke(selectionRect.insetBy(dx: strokeInset, dy: strokeInset))

        drawSizeLabel(for: selectionRect, in: bounds, context: context)
    }

    internal static func labelRect(
        for textSize: CGSize,
        selectionRect: CGRect,
        in bounds: CGRect
    ) -> CGRect {
        let boxWidth = textSize.width + (labelHorizontalPadding * 2)
        let boxHeight = textSize.height + (labelVerticalPadding * 2)

        var originX = selectionRect.midX - (boxWidth / 2)
        let minX = bounds.minX + labelOffset
        let maxX = bounds.maxX - boxWidth - labelOffset
        if maxX >= minX {
            originX = min(max(originX, minX), maxX)
        } else {
            originX = minX
        }

        // Above the selection rect in AppKit coordinates; fall back below if near the top edge.
        let aboveY = selectionRect.maxY + labelOffset
        let belowY = selectionRect.minY - boxHeight - labelOffset
        let originY: CGFloat
        if aboveY + boxHeight <= bounds.maxY - labelOffset {
            originY = aboveY
        } else {
            originY = max(bounds.minY + labelOffset, belowY)
        }

        return CGRect(x: originX, y: originY, width: boxWidth, height: boxHeight)
    }

    private static func drawSizeLabel(
        for selectionRect: CGRect,
        in bounds: CGRect,
        context: CGContext
    ) {
        let sizeText = "\(Int(selectionRect.width)) × \(Int(selectionRect.height))"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: labelFont,
            .foregroundColor: labelTextColor
        ]
        let attributedString = NSAttributedString(string: sizeText, attributes: attributes)
        let textSize = attributedString.size()
        let boxRect = labelRect(for: textSize, selectionRect: selectionRect, in: bounds)

        context.setFillColor(labelBackgroundColor.cgColor)
        let path = CGPath(
            roundedRect: boxRect,
            cornerWidth: labelCornerRadius,
            cornerHeight: labelCornerRadius,
            transform: nil
        )
        context.addPath(path)
        context.fillPath()

        let textOrigin = NSPoint(
            x: boxRect.minX + labelHorizontalPadding,
            y: boxRect.minY + labelVerticalPadding
        )
        attributedString.draw(at: textOrigin)
    }
}
