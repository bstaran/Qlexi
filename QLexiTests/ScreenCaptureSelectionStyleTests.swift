import AppKit
@testable import QLexi
import XCTest

final class ScreenCaptureSelectionStyleTests: XCTestCase {
    private let accuracy: CGFloat = 0.01

    func testSelectionMetricsAndFixedTealColorsMatchDesignSpec() throws {
        XCTAssertEqual(ScreenCaptureSelectionStyle.lineWidth, AppStroke.hairline)
        XCTAssertEqual(ScreenCaptureSelectionStyle.strokeInset, 0.5, accuracy: 0.001)
        XCTAssertEqual(ScreenCaptureSelectionStyle.fillAlpha, 0.12, accuracy: 0.001)
        XCTAssertEqual(ScreenCaptureSelectionStyle.labelCornerRadius, AppRadius.xSmall)
        XCTAssertEqual(ScreenCaptureSelectionStyle.labelOffset, AppSpacing.xSmall)
        XCTAssertEqual(
            ScreenCaptureSelectionStyle.labelFontSize,
            ThemeTypography().pointSize(for: .metadataStrong)
        )

        let stroke = try XCTUnwrap(ScreenCaptureSelectionStyle.strokeColor.usingColorSpace(.sRGB))
        XCTAssertEqual(stroke.redComponent, 13.0 / 255.0, accuracy: accuracy)
        XCTAssertEqual(stroke.greenComponent, 148.0 / 255.0, accuracy: accuracy)
        XCTAssertEqual(stroke.blueComponent, 136.0 / 255.0, accuracy: accuracy)
        XCTAssertEqual(stroke.alphaComponent, 1.0, accuracy: accuracy)

        let fill = try XCTUnwrap(ScreenCaptureSelectionStyle.fillColor.usingColorSpace(.sRGB))
        XCTAssertEqual(fill.redComponent, 13.0 / 255.0, accuracy: accuracy)
        XCTAssertEqual(fill.greenComponent, 148.0 / 255.0, accuracy: accuracy)
        XCTAssertEqual(fill.blueComponent, 136.0 / 255.0, accuracy: accuracy)
        XCTAssertEqual(fill.alphaComponent, 0.12, accuracy: accuracy)
    }

    func testSizeLabelPlacesAboveSelectionWithSpaceXSOffsetAndFlipsNearTop() {
        let bounds = CGRect(x: 0, y: 0, width: 800, height: 600)
        let textSize = CGSize(width: 60, height: 14)

        let midSelection = CGRect(x: 200, y: 200, width: 160, height: 100)
        let aboveRect = ScreenCaptureSelectionStyle.labelRect(
            for: textSize,
            selectionRect: midSelection,
            in: bounds
        )
        XCTAssertEqual(aboveRect.minY, midSelection.maxY + AppSpacing.xSmall, accuracy: 0.01)

        let topSelection = CGRect(x: 200, y: 500, width: 160, height: 96)
        let flippedRect = ScreenCaptureSelectionStyle.labelRect(
            for: textSize,
            selectionRect: topSelection,
            in: bounds
        )
        XCTAssertEqual(flippedRect.maxY, topSelection.minY - AppSpacing.xSmall, accuracy: 0.01)
    }

    func testSelectionDrawingHasNoDashedLinePattern() throws {
        let viewSource = try sourceContents(at: "QLexi/macOS/Views/ScreenCaptureView.swift")
        let styleSource = try sourceContents(at: "QLexi/macOS/Views/ScreenCaptureSelectionStyle.swift")

        XCTAssertFalse(viewSource.contains("setLineDash"))
        XCTAssertFalse(styleSource.contains("setLineDash"))
        XCTAssertTrue(styleSource.contains("insetBy(dx: strokeInset, dy: strokeInset)"))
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
}
