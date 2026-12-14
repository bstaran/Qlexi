import AppKit
@testable import QLexi
import SwiftUI
import XCTest

final class PrimitivesDesignTests: XCTestCase {
    private let theme = AnyThemeColors(SystemThemeColors())

    func testIconButtonSizesAndColorResolution() throws {
        XCTAssertEqual(IconButton.Size.regular.dimension, AppLayout.controlMedium)
        XCTAssertEqual(IconButton.Size.small.dimension, AppLayout.controlSmall)

        let idle = IconButton.resolveColors(
            isHovered: false,
            isOn: false,
            emphasis: .standard,
            theme: theme
        )
        XCTAssertEqual(try resolveAlpha(idle.background), 0, accuracy: 0.01)
        XCTAssertEqual(idle.foreground, theme.textSecondary)

        let hovered = IconButton.resolveColors(
            isHovered: true,
            isOn: false,
            emphasis: .standard,
            theme: theme
        )
        XCTAssertEqual(hovered.background, theme.hoverOverlay)
        XCTAssertEqual(hovered.foreground, theme.textPrimary)

        let active = IconButton.resolveColors(
            isHovered: false,
            isOn: true,
            emphasis: .standard,
            theme: theme
        )
        XCTAssertEqual(active.background, theme.brandPrimaryMuted)
        XCTAssertEqual(active.foreground, theme.brandPrimary)

        let favorite = IconButton.resolveColors(
            isHovered: false,
            isOn: true,
            emphasis: .favorite,
            theme: theme
        )
        XCTAssertEqual(try resolveAlpha(favorite.background), 0, accuracy: 0.01)
        XCTAssertEqual(favorite.foreground, theme.statusWarning)

        let disabledActive = IconButton.resolveColors(
            isHovered: true,
            isOn: true,
            isEnabled: false,
            emphasis: .standard,
            theme: theme
        )
        XCTAssertEqual(try resolveAlpha(disabledActive.background), 0, accuracy: 0.01)
        XCTAssertEqual(disabledActive.foreground, theme.textSecondary)
    }

    func testBadgeToneColorResolution() {
        let neutral = Badge.resolveColors(for: .neutral, theme: theme)
        XCTAssertEqual(neutral.foreground, theme.textSecondary)
        XCTAssertEqual(neutral.background, theme.hoverOverlay)

        let brand = Badge.resolveColors(for: .brand, theme: theme)
        XCTAssertEqual(brand.foreground, theme.brandPrimary)
        XCTAssertEqual(brand.background, theme.brandPrimaryMuted)

        let success = Badge.resolveColors(for: .success, theme: theme)
        XCTAssertEqual(success.foreground, theme.statusSuccess)
        XCTAssertEqual(success.background, theme.successTint)

        let error = Badge.resolveColors(for: .error, theme: theme)
        XCTAssertEqual(error.foreground, theme.statusError)
        XCTAssertEqual(error.background, theme.errorTint)

        let warning = Badge.resolveColors(for: .warning, theme: theme)
        XCTAssertEqual(warning.foreground, theme.statusWarning)
        XCTAssertEqual(warning.background, theme.warningTint)
    }

    func testLabeledTextEmphasisMapping() {
        XCTAssertEqual(LabeledText.typographyRole(for: .standard), .supporting)
        XCTAssertEqual(LabeledText.typographyRole(for: .strong), .body)
        XCTAssertEqual(LabeledText.typographyRole(for: .quiet), .supporting)

        XCTAssertEqual(LabeledText.foregroundColor(for: .standard, theme: theme), theme.textPrimary)
        XCTAssertEqual(LabeledText.foregroundColor(for: .strong, theme: theme), theme.textPrimary)
        XCTAssertEqual(LabeledText.foregroundColor(for: .quiet, theme: theme), theme.textSecondary)
    }

    func testInlineStatusKindAndSizeMapping() {
        XCTAssertNil(InlineStatus.systemImage(for: .progress))
        XCTAssertEqual(InlineStatus.systemImage(for: .success), "checkmark.circle.fill")
        XCTAssertEqual(InlineStatus.systemImage(for: .error), "exclamationmark.triangle")

        XCTAssertEqual(InlineStatus.spacing(for: .regular), AppSpacing.small)
        XCTAssertEqual(InlineStatus.spacing(for: .small), AppSpacing.xSmall)
        XCTAssertEqual(InlineStatus.typographyRole(for: .regular), .supporting)
        XCTAssertEqual(InlineStatus.typographyRole(for: .small), .metadata)

        XCTAssertEqual(InlineStatus.iconColor(for: .success, theme: theme), theme.statusSuccess)
        XCTAssertEqual(InlineStatus.iconColor(for: .error, theme: theme), theme.statusError)
        XCTAssertEqual(InlineStatus.textColor(for: .progress, theme: theme), theme.textSecondary)
        XCTAssertEqual(InlineStatus.textColor(for: .success, theme: theme), theme.textSecondary)
        XCTAssertEqual(InlineStatus.textColor(for: .error, theme: theme), theme.statusError)
    }

    func testSelectableRowSizesAndColorResolution() throws {
        XCTAssertEqual(SelectableRow.Size.row.height, AppLayout.controlMedium)
        XCTAssertEqual(SelectableRow.Size.row.iconSize, AppLayout.iconMedium)
        XCTAssertEqual(SelectableRow.Size.row.cornerRadius, AppRadius.small)

        XCTAssertEqual(SelectableRow.Size.tall.height, AppLayout.controlLarge)
        XCTAssertEqual(SelectableRow.Size.tall.iconSize, AppLayout.iconMedium)
        XCTAssertEqual(SelectableRow.Size.tall.cornerRadius, AppRadius.small)

        XCTAssertEqual(SelectableRow.Size.square.height, AppLayout.navButtonSize)
        XCTAssertEqual(SelectableRow.Size.square.iconSize, AppLayout.iconLarge)
        XCTAssertEqual(SelectableRow.Size.square.cornerRadius, AppRadius.medium)

        let idle = SelectableRow.resolveColors(isSelected: false, isHovered: false, theme: theme)
        XCTAssertEqual(try resolveAlpha(idle.background), 0, accuracy: 0.01)
        XCTAssertEqual(idle.icon, theme.textSecondary)
        XCTAssertEqual(idle.title, theme.textPrimary)

        let hovered = SelectableRow.resolveColors(isSelected: false, isHovered: true, theme: theme)
        XCTAssertEqual(hovered.background, theme.hoverOverlay)
        XCTAssertEqual(hovered.icon, theme.textPrimary)

        let selected = SelectableRow.resolveColors(isSelected: true, isHovered: false, theme: theme)
        XCTAssertEqual(selected.background, theme.brandPrimaryMuted)
        XCTAssertEqual(selected.icon, theme.brandPrimary)
    }

    func testSurfaceCardVariantsMatchDesignSpec() {
        XCTAssertEqual(SurfaceCardVariant.card.cornerRadius, AppRadius.medium)
        XCTAssertEqual(SurfaceCardVariant.card.contentSpacing, AppSpacing.medium)
        XCTAssertEqual(SurfaceCardVariant.card.padding.top, AppSpacing.large)
        XCTAssertFalse(SurfaceCardVariant.card.hasBorder)

        XCTAssertEqual(SurfaceCardVariant.inset.cornerRadius, AppRadius.small)
        XCTAssertEqual(SurfaceCardVariant.inset.contentSpacing, AppSpacing.medium)
        XCTAssertEqual(SurfaceCardVariant.inset.padding.top, AppSpacing.medium)
        XCTAssertTrue(SurfaceCardVariant.inset.hasBorder)

        XCTAssertEqual(SurfaceCardVariant.flat.cornerRadius, 0)
        XCTAssertEqual(SurfaceCardVariant.flat.contentSpacing, AppSpacing.small)
        XCTAssertEqual(SurfaceCardVariant.flat.padding.top, AppSpacing.small)
        XCTAssertEqual(SurfaceCardVariant.flat.padding.leading, 0)
        XCTAssertFalse(SurfaceCardVariant.flat.hasBorder)
    }

    func testSectionHeaderSizesAndAppButtonRolesMatchDesignSpec() {
        XCTAssertEqual(SectionHeaderSize.section.typographyRole, .sectionTitle)
        XCTAssertEqual(SectionHeaderSize.small.typographyRole, .control)
        XCTAssertEqual(SectionHeaderSize.caption.typographyRole, .metadata)
        XCTAssertEqual(SectionHeaderSize.section.foregroundColor(in: theme), theme.textPrimary)
        XCTAssertEqual(SectionHeaderSize.small.foregroundColor(in: theme), theme.textPrimary)
        XCTAssertEqual(SectionHeaderSize.caption.foregroundColor(in: theme), theme.textSecondary)

        XCTAssertEqual(AppButtonRole.primary.controlSize, .large)
        XCTAssertTrue(AppButtonRole.primary.usesBrandTint)
        XCTAssertEqual(AppButtonRole.secondary.controlSize, .regular)
        XCTAssertFalse(AppButtonRole.secondary.usesBrandTint)
        XCTAssertEqual(AppButtonRole.secondaryLarge.controlSize, .large)
        XCTAssertFalse(AppButtonRole.secondaryLarge.usesBrandTint)
        XCTAssertFalse(AppButtonRole.secondaryLarge.usesErrorTint)
        XCTAssertEqual(AppButtonRole.saveWord.controlSize, .small)
        XCTAssertTrue(AppButtonRole.saveWord.usesBrandTint)
        XCTAssertNil(AppButtonRole.lightweight.controlSize)
        XCTAssertEqual(AppButtonRole.stop.controlSize, .large)
        XCTAssertTrue(AppButtonRole.stop.usesErrorTint)
    }

    func testMenuPickerMetricsColorsAndSourceContract() throws {
        XCTAssertEqual(MenuPickerMetrics.height, AppLayout.controlMedium)
        XCTAssertEqual(MenuPickerMetrics.cornerRadius, AppRadius.small)
        XCTAssertEqual(MenuPickerMetrics.leadingPadding, AppSpacing.medium)
        XCTAssertEqual(MenuPickerMetrics.trailingPadding, AppSpacing.small)
        XCTAssertEqual(MenuPickerMetrics.defaultMinWidth, AppLayout.hudWidth / 2)
        XCTAssertEqual(MenuPickerMetrics.chevronSize, AppLayout.iconSmall)
        XCTAssertEqual(MenuPickerMetrics.focusLineWidth, AppStroke.focus)

        let idle = MenuPicker<String, EmptyView>.resolveBackground(
            isHovered: false,
            theme: theme
        )
        XCTAssertEqual(idle, theme.hoverOverlay)

        let hovered = MenuPicker<String, EmptyView>.resolveBackground(
            isHovered: true,
            theme: theme
        )
        XCTAssertEqual(hovered, theme.buttonSecondaryHover)

        let disabledHovered = MenuPicker<String, EmptyView>.resolveBackground(
            isHovered: true,
            isEnabled: false,
            theme: theme
        )
        XCTAssertEqual(disabledHovered, theme.hoverOverlay)

        let source = try sourceContents(at: "QLexi/macOS/Views/Components/Primitives/MenuPicker.swift")
        XCTAssertTrue(source.contains("Menu {"))
        XCTAssertTrue(source.contains(".pickerStyle(.inline)"))
        XCTAssertTrue(source.contains(".menuStyle(.button)"))
        XCTAssertTrue(source.contains(".buttonStyle(.plain)"))
        XCTAssertTrue(source.contains(".menuIndicator(.hidden)"))
        XCTAssertTrue(source.contains("@FocusState"))
        XCTAssertTrue(source.contains(".accessibilityLabel(title)"))
        XCTAssertTrue(source.contains(".accessibilityValue(selectedLabel)"))
        XCTAssertTrue(source.contains("accessibilityReduceMotion"))
        XCTAssertFalse(source.contains(".menuStyle(.borderlessButton)"))
    }

    // MARK: - Helpers

    private var projectRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func sourceContents(at path: String) throws -> String {
        let url = projectRootURL.appending(path: path)
        return try String(contentsOf: url, encoding: .utf8)
    }

    private func resolveAlpha(_ color: Color) throws -> CGFloat {
        let appearance = try XCTUnwrap(NSAppearance(named: .aqua))
        var alpha: CGFloat = -1
        appearance.performAsCurrentDrawingAppearance {
            if let srgb = NSColor(color).usingColorSpace(.sRGB) {
                alpha = srgb.alphaComponent
            }
        }
        return alpha
    }
}
