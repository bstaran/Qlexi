import AppKit
import CoreText
import SwiftUI

// MARK: - App Typography Role

internal enum AppTypographyRole: Equatable, Sendable {
    case workspaceTitle
    case sectionTitle
    case body
    case supporting
    case control
    case metadata
    case metadataStrong
    case code
}

// MARK: - Theme Typography

internal struct ThemeTypography: Equatable, Sendable {
    internal let fontChoice: AppFontChoice
    internal let baseFontSize: Double

    internal static let `default` = ThemeTypography(
        fontChoice: ThemeSettings.defaultFontChoice,
        baseFontSize: ThemeSettings.defaultFontSize
    )

    internal init(
        fontChoice: AppFontChoice = ThemeSettings.defaultFontChoice,
        baseFontSize: Double = ThemeSettings.defaultFontSize
    ) {
        self.fontChoice = fontChoice
        self.baseFontSize = ThemeSettings.clampedFontSize(baseFontSize)
    }

    internal init(settings: ThemeSettings) {
        self.init(
            fontChoice: settings.fontChoice,
            baseFontSize: settings.fontSize
        )
    }

    // MARK: - Semantic Font Properties

    internal var workspaceTitle: Font { font(for: .workspaceTitle) }
    internal var sectionTitle: Font { font(for: .sectionTitle) }
    internal var body: Font { font(for: .body) }
    internal var supporting: Font { font(for: .supporting) }
    internal var control: Font { font(for: .control) }
    internal var metadata: Font { font(for: .metadata) }
    internal var metadataStrong: Font { font(for: .metadataStrong) }
    internal var code: Font { font(for: .code) }

    // MARK: - Metrics

    internal var scaleFactor: Double {
        baseFontSize / ThemeSettings.defaultFontSize
    }

    internal var usesDefaultSystemFonts: Bool {
        fontChoice == .system && baseFontSize == ThemeSettings.defaultFontSize
    }

    internal var bodyLineSpacing: CGFloat {
        (pointSize(for: .body) * 0.3).rounded()
    }

    internal func pointSize(for role: AppTypographyRole) -> CGFloat {
        let base: Double
        let minimum: Double
        switch role {
        case .workspaceTitle:
            base = 16.0
            minimum = 13.0
        case .sectionTitle:
            base = 14.0
            minimum = 11.0
        case .body:
            base = 13.0
            minimum = ThemeSettings.minFontSize
        case .supporting:
            base = 12.0
            minimum = 10.5
        case .control:
            base = 12.0
            minimum = 10.5
        case .metadata, .metadataStrong:
            base = 10.0
            minimum = 9.0
        case .code:
            base = 12.0
            minimum = 10.0
        }

        let scaled = (base * scaleFactor * 2).rounded() / 2
        return CGFloat(max(minimum, scaled))
    }

    internal func defaultWeight(for role: AppTypographyRole) -> Font.Weight {
        switch role {
        case .workspaceTitle, .sectionTitle, .control:
            return .medium
        case .metadataStrong:
            return .semibold
        case .body, .supporting, .metadata, .code:
            return .regular
        }
    }

    // MARK: - Font Resolution

    internal func font(for role: AppTypographyRole, weight: Font.Weight? = nil) -> Font {
        if role == .code {
            return .system(
                size: pointSize(for: .code),
                weight: weight ?? defaultWeight(for: .code),
                design: .monospaced
            )
        }

        if usesDefaultSystemFonts {
            let semantic = defaultSemanticFont(for: role)
            if let weight {
                return semantic.weight(weight)
            }
            return semantic
        }

        let resolvedSize = pointSize(for: role)
        let resolvedWeight = weight ?? defaultWeight(for: role)

        switch fontChoice {
        case .system:
            return .system(size: resolvedSize, weight: resolvedWeight, design: .default)
        case .rounded:
            return .system(size: resolvedSize, weight: resolvedWeight, design: .rounded)
        case .serif:
            return .system(size: resolvedSize, weight: resolvedWeight, design: .serif)
        case .monospaced:
            return .system(size: resolvedSize, weight: resolvedWeight, design: .monospaced)
        case let .custom(familyName):
            return Self.resolveCustomFont(
                familyName: familyName,
                size: resolvedSize,
                weight: resolvedWeight
            )
        }
    }

    // MARK: - Installed Font Families

    internal static func availableSystemFontFamilies() -> [String] {
        NSFontManager.shared.availableFontFamilies
            .filter { !$0.hasPrefix(".") }
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    // MARK: - Private Helpers

    private func defaultSemanticFont(for role: AppTypographyRole) -> Font {
        switch role {
        case .workspaceTitle:
            return AppTypography.workspaceTitle
        case .sectionTitle:
            return AppTypography.sectionTitle
        case .body:
            return AppTypography.body
        case .supporting:
            return AppTypography.supporting
        case .control:
            return AppTypography.control
        case .metadata:
            return AppTypography.metadata
        case .metadataStrong:
            return AppTypography.metadataStrong
        case .code:
            return .system(.callout, design: .monospaced)
        }
    }

    private static func resolveCustomFont(
        familyName: String,
        size: CGFloat,
        weight: Font.Weight
    ) -> Font {
        guard let members = NSFontManager.shared.availableMembers(ofFontFamily: familyName),
              !members.isEmpty else {
            return .system(size: size, weight: weight, design: .default)
        }

        let descriptor = NSFontDescriptor(fontAttributes: [
            .family: familyName,
            .traits: [NSFontDescriptor.TraitKey.weight: nsFontWeight(for: weight)]
        ])

        if let matchedFont = NSFont(descriptor: descriptor, size: size) {
            return Font(matchedFont as CTFont)
        }

        return .custom(familyName, size: size).weight(weight)
    }

    private static func nsFontWeight(for weight: Font.Weight) -> NSFont.Weight {
        switch weight {
        case .ultraLight:
            return .ultraLight
        case .thin:
            return .thin
        case .light:
            return .light
        case .medium:
            return .medium
        case .semibold:
            return .semibold
        case .bold:
            return .bold
        case .heavy:
            return .heavy
        case .black:
            return .black
        default:
            return .regular
        }
    }
}

// MARK: - Typography Environment Key

private struct ThemeTypographyKey: EnvironmentKey {
    static let defaultValue = ThemeTypography.default
}

internal extension EnvironmentValues {
    var typography: ThemeTypography {
        get { self[ThemeTypographyKey.self] }
        set { self[ThemeTypographyKey.self] = newValue }
    }
}
