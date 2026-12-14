import CoreGraphics
@testable import QLexi
import SwiftUI
import XCTest

final class DirectTranslationPanelLayoutTests: XCTestCase {
    func testMeasuredLoadingShortAndLongContentHeightsStayWithinReadableBounds() {
        XCTAssertEqual(
            DirectTranslationPanelLayout.panelHeight(forContentHeight: 16),
            DirectTranslationLayout.minimumHeight
        )
        XCTAssertEqual(
            DirectTranslationPanelLayout.panelHeight(forContentHeight: 80),
            140
        )
        XCTAssertEqual(
            DirectTranslationPanelLayout.panelHeight(forContentHeight: 500),
            DirectTranslationLayout.maximumHeight
        )
    }

    func testFrameUsesRightAndBelowPlacementWhenSpaceIsAvailable() {
        let frame = DirectTranslationPanelLayout.frame(
            cursorLocation: CGPoint(x: 120, y: 640),
            measuredPanelHeight: 160,
            visibleFrame: CGRect(x: 0, y: 0, width: 1_000, height: 800)
        )

        XCTAssertEqual(frame, CGRect(x: 136, y: 464, width: 320, height: 160))
    }

    func testFrameMovesLeftWhenRightSideWouldOverflow() {
        let frame = DirectTranslationPanelLayout.frame(
            cursorLocation: CGPoint(x: 900, y: 640),
            measuredPanelHeight: 160,
            visibleFrame: CGRect(x: 0, y: 0, width: 1_000, height: 800)
        )

        XCTAssertEqual(frame, CGRect(x: 564, y: 464, width: 320, height: 160))
    }

    func testFrameMovesAboveCursorWhenBelowWouldOverflow() {
        let frame = DirectTranslationPanelLayout.frame(
            cursorLocation: CGPoint(x: 120, y: 60),
            measuredPanelHeight: 160,
            visibleFrame: CGRect(x: 0, y: 0, width: 1_000, height: 800)
        )

        XCTAssertEqual(frame, CGRect(x: 136, y: 76, width: 320, height: 160))
    }

    func testStreamingHeightGrowthKeepsAbovePlacementAndCursorAnchorStable() {
        let cursorLocation = CGPoint(x: 120, y: 200)
        let visibleFrame = CGRect(x: 0, y: 0, width: 1_000, height: 800)
        let heights: [CGFloat] = [160, 200, 340]

        let frames = heights.map { height in
            DirectTranslationPanelLayout.frame(
                cursorLocation: cursorLocation,
                measuredPanelHeight: height,
                visibleFrame: visibleFrame
            )
        }

        XCTAssertEqual(frames.map(\.height), heights)
        XCTAssertEqual(Set(frames.map(\.minY)), [216])
        XCTAssertTrue(frames.allSatisfy { $0.minY == cursorLocation.y + 16 })
    }

    func testTopClampUsesActualPanelHeight() {
        let frame = DirectTranslationPanelLayout.frame(
            cursorLocation: CGPoint(x: 120, y: 100),
            measuredPanelHeight: 120,
            visibleFrame: CGRect(x: 0, y: 0, width: 1_000, height: 200)
        )

        XCTAssertEqual(frame.minY, 76)
        XCTAssertEqual(frame.maxY, 196)
        XCTAssertEqual(frame.height, 120)
    }

    func testFrameTreatsMeasuredPanelHeightAsTotalWithoutAddingChromeAgain() {
        let measuredPanelHeight: CGFloat = 140

        let frame = DirectTranslationPanelLayout.frame(
            cursorLocation: CGPoint(x: 120, y: 640),
            measuredPanelHeight: measuredPanelHeight,
            visibleFrame: CGRect(x: 0, y: 0, width: 1_000, height: 800)
        )

        XCTAssertEqual(frame.height, measuredPanelHeight)
    }

    func testFrameShrinksLongContentToFitShortVisibleFrame() {
        let visibleFrame = CGRect(x: 10, y: 20, width: 500, height: 300)

        let frame = DirectTranslationPanelLayout.frame(
            cursorLocation: CGPoint(x: 250, y: 170),
            measuredPanelHeight: 500,
            visibleFrame: visibleFrame
        )

        XCTAssertEqual(frame.height, 292)
        XCTAssertGreaterThanOrEqual(frame.minX, visibleFrame.minX)
        XCTAssertLessThanOrEqual(frame.maxX, visibleFrame.maxX)
        XCTAssertGreaterThanOrEqual(frame.minY, visibleFrame.minY)
        XCTAssertLessThanOrEqual(frame.maxY, visibleFrame.maxY)
    }

    func testPinnedFramePreservesDraggedHorizontalAndTopAnchorsWhenHeightChanges() {
        let frame = DirectTranslationPanelLayout.pinnedFrame(
            currentFrame: CGRect(x: 500, y: 300, width: 320, height: 120),
            measuredPanelHeight: 200,
            visibleFrame: CGRect(x: 0, y: 0, width: 1_000, height: 800)
        )

        XCTAssertEqual(frame.minX, 500)
        XCTAssertEqual(frame.maxY, 420)
        XCTAssertEqual(frame.height, 200)
    }

    func testPinnedFrameClampsDraggedAnchorAndResolvedHeightInsideVisibleFrame() {
        let visibleFrame = CGRect(x: 100, y: 50, width: 1_000, height: 800)

        let frame = DirectTranslationPanelLayout.pinnedFrame(
            currentFrame: CGRect(x: 1_000, y: 780, width: 320, height: 120),
            measuredPanelHeight: 500,
            visibleFrame: visibleFrame
        )

        XCTAssertEqual(frame, CGRect(x: 776, y: 506, width: 320, height: 340))
        XCTAssertGreaterThanOrEqual(frame.minX, visibleFrame.minX)
        XCTAssertLessThanOrEqual(frame.maxX, visibleFrame.maxX)
        XCTAssertGreaterThanOrEqual(frame.minY, visibleFrame.minY)
        XCTAssertLessThanOrEqual(frame.maxY, visibleFrame.maxY)
    }

    func testFloatingSurfaceShadowInsetsPreserveContentAnchorsAcrossPanelConversion() {
        let visibleFrame = CGRect(x: 0, y: 0, width: 1_000, height: 800)
        let contentFrame = DirectTranslationPanelLayout.frame(
            cursorLocation: CGPoint(x: 120, y: 640),
            measuredPanelHeight: 160,
            visibleFrame: visibleFrame
        )
        let panelFrame = FloatingSurfaceMetrics.panelFrame(forContentFrame: contentFrame)

        XCTAssertEqual(
            FloatingSurfaceMetrics.contentFrame(forPanelFrame: panelFrame),
            contentFrame
        )

        let pinnedContent = DirectTranslationPanelLayout.pinnedFrame(
            currentFrame: FloatingSurfaceMetrics.contentFrame(forPanelFrame: panelFrame),
            measuredPanelHeight: 220,
            visibleFrame: visibleFrame
        )
        XCTAssertEqual(pinnedContent.minX, contentFrame.minX)
        XCTAssertEqual(pinnedContent.maxY, contentFrame.maxY)
        XCTAssertEqual(pinnedContent.height, 220)

        // Points inside the transparent shadow margin must be treated as outside the visible card.
        let shadowMarginPoint = CGPoint(x: panelFrame.minX + 4, y: panelFrame.minY + 4)
        XCTAssertTrue(panelFrame.contains(shadowMarginPoint))
        XCTAssertFalse(
            FloatingSurfaceMetrics.contentFrame(forPanelFrame: panelFrame).contains(shadowMarginPoint)
        )

        let localBounds = CGRect(origin: .zero, size: panelFrame.size)
        let flippedVisible = FloatingSurfaceMetrics.visibleBounds(in: localBounds, isFlipped: true)
        let unflippedVisible = FloatingSurfaceMetrics.visibleBounds(in: localBounds, isFlipped: false)
        XCTAssertEqual(flippedVisible.size, contentFrame.size)
        XCTAssertEqual(unflippedVisible.size, contentFrame.size)
        XCTAssertEqual(flippedVisible.minY, FloatingSurfaceMetrics.shadowInsets.top)
        XCTAssertEqual(unflippedVisible.minY, FloatingSurfaceMetrics.shadowInsets.bottom)
    }

    func testHUDReportsMeasuredSizeAndPanelAppliesIt() throws {
        let viewSource = try sourceContents(at: "QLexi/macOS/Views/DirectTranslationView.swift")
        let controllerSource = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")

        XCTAssertTrue(viewSource.contains("onContentSizeChange"))
        XCTAssertTrue(viewSource.contains(".onGeometryChange"))
        XCTAssertTrue(controllerSource.contains("onContentSizeChange:"))
        XCTAssertTrue(controllerSource.contains("updatePanelFrame"))
        XCTAssertTrue(controllerSource.contains("measuredPanelHeight"))
    }

    func testHUDGeometryReportingIncludesOCRTargetRowWithContent() throws {
        let viewSource = try sourceContents(at: "QLexi/macOS/Views/DirectTranslationView.swift")
        let body = try sourceSlice(
            viewSource,
            from: "var body: some View {",
            to: "// MARK: - Content Views"
        )

        let ocrControlsIndex = try XCTUnwrap(
            body.range(of: "ocrLanguageControls")?.lowerBound
        )
        let contentViewIndex = try XCTUnwrap(
            body.range(of: "\n                    contentView")?.lowerBound
        )
        let geometryIndex = try XCTUnwrap(
            body.range(of: ".onGeometryChange")?.lowerBound
        )
        let actionButtonsIndex = try XCTUnwrap(
            body.range(of: "\n            actionButtons")?.lowerBound
        )

        XCTAssertLessThan(ocrControlsIndex, contentViewIndex)
        XCTAssertLessThan(contentViewIndex, geometryIndex)
        XCTAssertLessThan(geometryIndex, actionButtonsIndex)
    }

    func testControllerCapturesCursorAnchorBeforeCreatingHostingContent() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")
        let showMethod = try sourceSlice(
            source,
            from: "func show(",
            to: "func dismiss()"
        )
        let anchorIndex = try XCTUnwrap(
            showMethod.range(of: "panelAnchorLocation = NSEvent.mouseLocation")?.lowerBound
        )
        let createPanelIndex = try XCTUnwrap(
            showMethod.range(of: "let panel = createPanel(")?.lowerBound
        )

        XCTAssertLessThan(anchorIndex, createPanelIndex)
    }

    func testHUDRemainsNonactivatingWhenPresented() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/DirectTranslationController.swift")

        XCTAssertTrue(source.contains("styleMask: [.borderless, .nonactivatingPanel]"))
        XCTAssertTrue(source.contains("panel.orderFrontRegardless()"))
        XCTAssertFalse(source.contains("makeKeyAndOrderFront"))
        XCTAssertFalse(source.contains("NSApp.activate"))
    }

    private var projectRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func sourceContents(at path: String) throws -> String {
        let url = projectRootURL.appending(path: path)
        return try String(contentsOf: url, encoding: .utf8)
    }

    private func sourceSlice(_ source: String, from start: String, to end: String) throws -> Substring {
        let startIndex = try XCTUnwrap(source.range(of: start)?.lowerBound)
        let endIndex = try XCTUnwrap(
            source.range(of: end, range: startIndex..<source.endIndex)?.lowerBound
        )
        return source[startIndex..<endIndex]
    }
}
