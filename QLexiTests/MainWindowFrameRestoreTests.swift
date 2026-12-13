@testable import QLexi
import XCTest

/// Regression tests for issue #3: the main window height must restore to the
/// stored frame instead of growing to the screen's visible height on launch.
///
/// Integration tests inject a throwaway autosave name, a dedicated
/// `UserDefaults` suite, and an explicit target screen so the user's real
/// `NSWindow Frame MainWindow` value is never read or overwritten.
@MainActor
final class MainWindowFrameRestoreTests: XCTestCase {
    // MARK: - Stored Frame Restoration (container regression)

    func testStoredFrameHeightIsPreservedAfterLayout() throws {
        let screen = try XCTUnwrap(NSScreen.main)
        let visible = screen.visibleFrame
        try XCTSkipUnless(
            visible.width >= 1200 && visible.height >= 800,
            "Stored-frame layout test needs a screen at least 1200x800."
        )
        let storedFrame = NSRect(x: visible.minX + 100, y: visible.minY + 100, width: 1100, height: 700)
        let fixture = try makeIsolatedWindow(storedFrame: storedFrame, screen: screen)
        defer { fixture.cleanup() }

        let window = fixture.window
        window.makeKeyAndOrderFront(nil)
        window.contentView?.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        window.contentView?.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))

        XCTAssertEqual(window.frame.height, storedFrame.height, accuracy: 1.0)
        XCTAssertEqual(window.frame.width, storedFrame.width, accuracy: 1.0)

        // The hosting controller lives inside an empty container pinned to all
        // four edges, not as the window's contentViewController directly.
        let container = try XCTUnwrap(window.contentViewController)
        XCTAssertEqual(container.children.count, 1)
        let hostedView = try XCTUnwrap(container.children.first?.view)
        XCTAssertEqual(hostedView.frame, container.view.bounds)
    }

    // MARK: - First Launch

    func testFirstLaunchAppliesDefaultContentSizeClampedToVisibleFrame() throws {
        let screen = try XCTUnwrap(NSScreen.main)
        let visible = screen.visibleFrame
        try XCTSkipUnless(
            visible.width >= 1180 && visible.height >= 760,
            "First-launch test needs a screen at least 1180x760."
        )
        let fixture = try makeIsolatedWindow(storedFrame: nil, screen: screen)
        defer { fixture.cleanup() }

        let window = fixture.window
        let contentSize = window.contentRect(forFrameRect: window.frame).size

        XCTAssertEqual(contentSize.width, 1180, accuracy: 1.0)
        XCTAssertEqual(contentSize.height, 760, accuracy: 1.0)
        XCTAssertEqual(window.minSize.width, 970, accuracy: 1.0)
        XCTAssertEqual(window.minSize.height, 620, accuracy: 1.0)
        // Centered in the target screen's visible frame.
        XCTAssertEqual(window.frame.midX, visible.midX, accuracy: 1.0)
        XCTAssertEqual(window.frame.midY, visible.midY, accuracy: 1.0)
    }

    // MARK: - Corrupted Max-Height Correction

    func testMaxHeightStoredFrameIsCorrectedKeepingStoredWidth() throws {
        let screen = try XCTUnwrap(NSScreen.main)
        let visible = screen.visibleFrame
        try XCTSkipUnless(
            visible.width >= 1180 && visible.height > 792,
            "Correction test needs a screen taller than the default window."
        )
        // Height equal to the visible height is the bug's corruption signature.
        let corrupted = NSRect(
            x: visible.minX + 100,
            y: visible.minY,
            width: 970,
            height: visible.height
        )
        let fixture = try makeIsolatedWindow(storedFrame: corrupted, screen: screen)
        defer { fixture.cleanup() }

        let window = fixture.window
        let contentSize = window.contentRect(forFrameRect: window.frame).size

        // Height resets to the default content height; stored width stands.
        XCTAssertEqual(contentSize.width, 970, accuracy: 1.0)
        XCTAssertEqual(contentSize.height, 760, accuracy: 1.0)
        XCTAssertLessThan(window.frame.height, visible.height)
    }

    func testSecondLaunchPreservesIntentionallyFullHeightFrame() throws {
        let screen = try XCTUnwrap(NSScreen.main)
        let visible = screen.visibleFrame
        try XCTSkipUnless(
            visible.width >= 1180 && visible.height > 792,
            "Correction test needs a screen taller than the default window."
        )
        let corrupted = NSRect(
            x: visible.minX + 100,
            y: visible.minY,
            width: 970,
            height: visible.height
        )
        let fixture = try makeIsolatedWindow(storedFrame: corrupted, screen: screen)
        defer { fixture.cleanup() }

        // First launch of the fixed build: one-time correction runs and the
        // migration flag is recorded in the injected suite.
        XCTAssertLessThan(fixture.window.frame.height, visible.height)

        // Second launch with the same suite/autosave name: the stored frame
        // still reads as full height, but the flag now preserves it.
        let secondWindow = try makeWindow(
            screen: screen,
            autosaveName: fixture.autosaveName,
            suiteName: fixture.suiteName
        )
        defer { secondWindow.close() }

        XCTAssertEqual(secondWindow.frame.height, visible.height, accuracy: 1.0)
    }

    // MARK: - Resolver (pure)

    func testParseStoredFrameReadsFirstFourComponents() {
        XCTAssertEqual(
            MainWindowFrameResolver.parseStoredFrame("991 0 970 1410 0 0 2560 1440 "),
            NSRect(x: 991, y: 0, width: 970, height: 1410)
        )
        XCTAssertEqual(
            MainWindowFrameResolver.parseStoredFrame("200.5 200 1100 700 "),
            NSRect(x: 200.5, y: 200, width: 1100, height: 700)
        )
        XCTAssertNil(MainWindowFrameResolver.parseStoredFrame(nil))
        XCTAssertNil(MainWindowFrameResolver.parseStoredFrame(""))
        XCTAssertNil(MainWindowFrameResolver.parseStoredFrame("200 200 1100"))
        XCTAssertNil(MainWindowFrameResolver.parseStoredFrame("200 200 0 700"))
    }

    func testResolverReturnsDefaultCenteredFrameWhenNoStoredFrame() {
        let visible = NSRect(x: 0, y: 30, width: 1920, height: 1050)
        let frame = MainWindowFrameResolver.frameToApply(
            storedFrame: nil,
            visibleFrame: visible,
            defaultFrameSize: NSSize(width: 1180, height: 792),
            correctsMaxHeight: true
        )

        XCTAssertEqual(frame.size, NSSize(width: 1180, height: 792))
        XCTAssertEqual(frame.midX, visible.midX)
        XCTAssertEqual(frame.midY, visible.midY)
    }

    func testResolverClampsDefaultFrameToSmallVisibleFrame() {
        let visible = NSRect(x: 0, y: 0, width: 800, height: 600)
        let frame = MainWindowFrameResolver.frameToApply(
            storedFrame: nil,
            visibleFrame: visible,
            defaultFrameSize: NSSize(width: 1180, height: 792),
            correctsMaxHeight: true
        )

        XCTAssertEqual(frame, visible)
    }

    func testResolverPreservesValidStoredFrame() {
        let visible = NSRect(x: 0, y: 0, width: 2560, height: 1410)
        let stored = NSRect(x: 300, y: 200, width: 1100, height: 700)
        let frame = MainWindowFrameResolver.frameToApply(
            storedFrame: stored,
            visibleFrame: visible,
            defaultFrameSize: NSSize(width: 1180, height: 792),
            correctsMaxHeight: true
        )

        XCTAssertEqual(frame, stored)
    }

    func testResolverCorrectsMaxHeightStoredFrameKeepingStoredWidth() {
        let visible = NSRect(x: 0, y: 0, width: 2560, height: 1410)
        let stored = NSRect(x: 991, y: 0, width: 970, height: 1410)
        let frame = MainWindowFrameResolver.frameToApply(
            storedFrame: stored,
            visibleFrame: visible,
            defaultFrameSize: NSSize(width: 1180, height: 792),
            correctsMaxHeight: true
        )

        // Height resets to the default; the user-chosen width is kept.
        XCTAssertEqual(frame.size, NSSize(width: 970, height: 792))
        XCTAssertEqual(frame.midX, visible.midX)
        XCTAssertEqual(frame.midY, visible.midY)
    }

    func testResolverPreservesMaxHeightStoredFrameAfterCorrectionAlreadyApplied() {
        let visible = NSRect(x: 0, y: 0, width: 2560, height: 1410)
        let stored = NSRect(x: 991, y: 0, width: 970, height: 1410)
        let frame = MainWindowFrameResolver.frameToApply(
            storedFrame: stored,
            visibleFrame: visible,
            defaultFrameSize: NSSize(width: 1180, height: 792),
            correctsMaxHeight: false
        )

        // One-time migration already ran: a full-height frame now stands.
        XCTAssertEqual(frame, stored)
    }

    func testResolverClampsOversizedStoredFrameIntoVisibleFrame() {
        let visible = NSRect(x: 100, y: 50, width: 1000, height: 800)
        // Larger than the screen on both axes, origin outside the visible frame.
        let stored = NSRect(x: 2000, y: 2000, width: 1600, height: 1200)
        let frame = MainWindowFrameResolver.frameToApply(
            storedFrame: stored,
            visibleFrame: visible,
            defaultFrameSize: NSSize(width: 1180, height: 792),
            correctsMaxHeight: true
        )

        XCTAssertEqual(frame.size, visible.size)
        XCTAssertTrue(visible.contains(frame.origin))
        XCTAssertEqual(frame.maxX, visible.maxX)
        XCTAssertEqual(frame.maxY, visible.maxY)
    }

    func testResolverClampsPartiallyOffscreenStoredFrame() {
        let visible = NSRect(x: 0, y: 0, width: 1920, height: 1080)
        let stored = NSRect(x: 1800, y: 900, width: 1100, height: 700)
        let frame = MainWindowFrameResolver.frameToApply(
            storedFrame: stored,
            visibleFrame: visible,
            defaultFrameSize: NSSize(width: 1180, height: 792),
            correctsMaxHeight: true
        )

        XCTAssertEqual(frame.size, stored.size)
        XCTAssertEqual(frame.maxX, visible.maxX)
        XCTAssertEqual(frame.maxY, visible.maxY)
    }

    func testTargetVisibleFramePicksScreenContainingStoredCenter() {
        let main = NSRect(x: 0, y: 0, width: 1920, height: 1050)
        let side = NSRect(x: 1920, y: 0, width: 1280, height: 800)
        let storedOnSide = NSRect(x: 2100, y: 100, width: 1100, height: 700)

        let picked = MainWindowFrameResolver.targetVisibleFrame(
            storedFrame: storedOnSide,
            visibleFrames: [main, side],
            fallbackVisibleFrame: main
        )
        XCTAssertEqual(picked, side)

        // Center on no known screen: fall back.
        let orphan = NSRect(x: 5000, y: 5000, width: 800, height: 600)
        let fallback = MainWindowFrameResolver.targetVisibleFrame(
            storedFrame: orphan,
            visibleFrames: [main, side],
            fallbackVisibleFrame: main
        )
        XCTAssertEqual(fallback, main)

        // No stored frame: fall back.
        let firstLaunch = MainWindowFrameResolver.targetVisibleFrame(
            storedFrame: nil,
            visibleFrames: [main, side],
            fallbackVisibleFrame: side
        )
        XCTAssertEqual(firstLaunch, side)
    }

    // MARK: - Fixture

    private struct IsolatedWindowFixture {
        let window: NSWindow
        let autosaveName: String
        let suiteName: String

        func cleanup() {
            window.close()
            UserDefaults.standard.removeObject(forKey: "NSWindow Frame \(autosaveName)")
            UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
        }
    }

    private func makeIsolatedWindow(storedFrame: NSRect?, screen: NSScreen) throws -> IsolatedWindowFixture {
        let autosaveName = "MainWindowFrameRestoreTest-\(UUID().uuidString)"
        let suiteName = "QLexiTests.MainWindowFrameRestore.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))

        if let storedFrame {
            let screenFrame = screen.frame
            let value = "\(storedFrame.minX) \(storedFrame.minY) \(storedFrame.width) \(storedFrame.height) "
                + "\(screenFrame.minX) \(screenFrame.minY) \(screenFrame.width) \(screenFrame.height) "
            defaults.set(value, forKey: "NSWindow Frame \(autosaveName)")
        }

        let window = try makeWindow(screen: screen, autosaveName: autosaveName, suiteName: suiteName)
        return IsolatedWindowFixture(window: window, autosaveName: autosaveName, suiteName: suiteName)
    }

    private func makeWindow(screen: NSScreen, autosaveName: String, suiteName: String) throws -> NSWindow {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        let delegate = AppDelegate()
        let window = delegate.makeMainWindow(
            autosaveName: autosaveName,
            defaults: defaults,
            targetScreen: screen
        )
        // The window's delegate is weak, but the root view retains the
        // coordinator/view model it needs, so releasing the delegate after
        // creation is safe for these assertions.
        return window
    }
}
