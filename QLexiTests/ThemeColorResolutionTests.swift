import AppKit
@testable import QLexi
import SwiftUI
import XCTest

final class ThemeColorResolutionTests: XCTestCase {
    private let accuracy: CGFloat = 0.01

    func testNeutralHoverOverlayResolvesPerAppearance() throws {
        let theme = AnyThemeColors(SystemThemeColors())

        let light = try resolveSRGB(theme.hoverOverlay, appearance: .aqua)
        XCTAssertEqual(light.red, 0.0, accuracy: accuracy)
        XCTAssertEqual(light.green, 0.0, accuracy: accuracy)
        XCTAssertEqual(light.blue, 0.0, accuracy: accuracy)
        XCTAssertEqual(light.alpha, 0.06, accuracy: accuracy)

        let dark = try resolveSRGB(theme.hoverOverlay, appearance: .darkAqua)
        XCTAssertEqual(dark.red, 1.0, accuracy: accuracy)
        XCTAssertEqual(dark.green, 1.0, accuracy: accuracy)
        XCTAssertEqual(dark.blue, 1.0, accuracy: accuracy)
        XCTAssertEqual(dark.alpha, 0.08, accuracy: accuracy)
    }

    func testButtonSecondaryHoverResolvesPerAppearance() throws {
        let theme = AnyThemeColors(SystemThemeColors())

        let light = try resolveSRGB(theme.buttonSecondaryHover, appearance: .aqua)
        XCTAssertEqual(light.red, 0.0, accuracy: accuracy)
        XCTAssertEqual(light.green, 0.0, accuracy: accuracy)
        XCTAssertEqual(light.blue, 0.0, accuracy: accuracy)
        XCTAssertEqual(light.alpha, 0.10, accuracy: accuracy)

        let dark = try resolveSRGB(theme.buttonSecondaryHover, appearance: .darkAqua)
        XCTAssertEqual(dark.red, 1.0, accuracy: accuracy)
        XCTAssertEqual(dark.green, 1.0, accuracy: accuracy)
        XCTAssertEqual(dark.blue, 1.0, accuracy: accuracy)
        XCTAssertEqual(dark.alpha, 0.12, accuracy: accuracy)
    }

    func testSurfaceMutedAndScrimResolvePerAppearance() throws {
        let theme = AnyThemeColors(SystemThemeColors())

        let mutedLight = try resolveSRGB(theme.surfaceMuted, appearance: .aqua)
        XCTAssertEqual(mutedLight.red, 0.0, accuracy: accuracy)
        XCTAssertEqual(mutedLight.green, 0.0, accuracy: accuracy)
        XCTAssertEqual(mutedLight.blue, 0.0, accuracy: accuracy)
        XCTAssertEqual(mutedLight.alpha, 0.035, accuracy: accuracy)

        let mutedDark = try resolveSRGB(theme.surfaceMuted, appearance: .darkAqua)
        XCTAssertEqual(mutedDark.red, 1.0, accuracy: accuracy)
        XCTAssertEqual(mutedDark.green, 1.0, accuracy: accuracy)
        XCTAssertEqual(mutedDark.blue, 1.0, accuracy: accuracy)
        XCTAssertEqual(mutedDark.alpha, 0.05, accuracy: accuracy)

        let scrimLight = try resolveSRGB(theme.scrim, appearance: .aqua)
        XCTAssertEqual(scrimLight.red, 0.0, accuracy: accuracy)
        XCTAssertEqual(scrimLight.alpha, 0.28, accuracy: accuracy)

        let scrimDark = try resolveSRGB(theme.scrim, appearance: .darkAqua)
        XCTAssertEqual(scrimDark.red, 0.0, accuracy: accuracy)
        XCTAssertEqual(scrimDark.alpha, 0.52, accuracy: accuracy)
    }

    func testStatusTintsAndSurfaceTokensPreserveExpectedAlphas() throws {
        let theme = AnyThemeColors(SystemThemeColors())

        for appearance in [NSAppearance.Name.aqua, .darkAqua] {
            let success = try resolveSRGB(theme.successTint, appearance: appearance)
            let error = try resolveSRGB(theme.errorTint, appearance: appearance)
            let warning = try resolveSRGB(theme.warningTint, appearance: appearance)
            let hud = try resolveSRGB(theme.hudBackground, appearance: appearance)
            let onAccent = try resolveSRGB(theme.textOnAccent, appearance: appearance)
            let captureLabel = try resolveSRGB(theme.captureLabelBackground, appearance: appearance)

            XCTAssertEqual(success.alpha, 0.14, accuracy: accuracy)
            XCTAssertEqual(error.alpha, 0.14, accuracy: accuracy)
            XCTAssertEqual(warning.alpha, 0.14, accuracy: accuracy)
            XCTAssertEqual(hud.alpha, 0.82, accuracy: accuracy)
            XCTAssertEqual(onAccent.red, 1.0, accuracy: accuracy)
            XCTAssertEqual(onAccent.green, 1.0, accuracy: accuracy)
            XCTAssertEqual(onAccent.blue, 1.0, accuracy: accuracy)
            XCTAssertEqual(onAccent.alpha, 1.0, accuracy: accuracy)
            XCTAssertEqual(captureLabel.red, 0.0, accuracy: accuracy)
            XCTAssertEqual(captureLabel.alpha, 0.75, accuracy: accuracy)
        }
    }

    func testAccentDerivedTokensFollowAccentPreset() throws {
        let teal = try resolveSRGB(AppAccentColor.teal.color, appearance: .aqua)

        for preset in AppAccentColor.allCases {
            let theme = AnyThemeColors(SystemThemeColors(accentColor: preset.color))
            let muted = try resolveSRGB(theme.brandPrimaryMuted, appearance: .aqua)
            let captureFill = try resolveSRGB(theme.captureFill, appearance: .aqua)

            XCTAssertEqual(muted.alpha, 0.16, accuracy: accuracy)
            XCTAssertEqual(captureFill.red, teal.red, accuracy: accuracy)
            XCTAssertEqual(captureFill.green, teal.green, accuracy: accuracy)
            XCTAssertEqual(captureFill.blue, teal.blue, accuracy: accuracy)
            XCTAssertEqual(captureFill.alpha, 0.12, accuracy: accuracy)
        }
    }

    // MARK: - Helpers

    private struct RGBAComponents {
        let red: CGFloat
        let green: CGFloat
        let blue: CGFloat
        let alpha: CGFloat
    }

    private func resolveSRGB(
        _ color: Color,
        appearance appearanceName: NSAppearance.Name
    ) throws -> RGBAComponents {
        let appearance = try XCTUnwrap(NSAppearance(named: appearanceName))
        var resolved: NSColor?
        appearance.performAsCurrentDrawingAppearance {
            resolved = NSColor(color).usingColorSpace(.sRGB)
        }
        let srgb = try XCTUnwrap(resolved)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        srgb.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return RGBAComponents(red: red, green: green, blue: blue, alpha: alpha)
    }
}
