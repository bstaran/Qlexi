import AppKit
import SwiftUI

/// Empty container controller installed as the main window's `contentViewController`.
///
/// Issue #3: installing the `NSHostingController` directly as the content view
/// controller made `NSHostingView` resize the window on every layout pass
/// (+32pt titlebar height each time, until the visible frame was reached).
/// Hosting inside this container and pinning the hosting view to all four
/// edges keeps the restored window frame stable while preserving the
/// `safeAreaRegions = []` unified titlebar integration.
final class MainWindowContentController<Content: View>: NSViewController {
    // MARK: - Properties

    let hostingController: NSHostingController<Content>

    // MARK: - Initialization

    init(hostingController: NSHostingController<Content>) {
        self.hostingController = hostingController
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    // MARK: - View Lifecycle

    override func loadView() {
        view = NSView()
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        addChild(hostingController)
        let hostingView = hostingController.view
        hostingView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hostingView)

        NSLayoutConstraint.activate([
            hostingView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hostingView.topAnchor.constraint(equalTo: view.topAnchor),
            hostingView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
}

/// Pure frame math for restoring the main window (issue #3).
///
/// Kept free of `AppKit` screen/window objects so the correction rules can be
/// unit-tested with synthetic frames. All rects here are window-frame rects
/// (screen coordinates), except `defaultContentSize`, which is a content size
/// that callers convert with `NSWindow.frameRect(forContentRect:)`.
enum MainWindowFrameResolver {
    // MARK: - Constants

    /// Default main window content size for first launch and for correcting
    /// frames corrupted by the height-growth bug.
    static let defaultContentSize = NSSize(width: 1180, height: 760)

    /// Tolerance for treating a stored height as "exactly the visible height".
    private static let heightEqualityTolerance: CGFloat = 1

    // MARK: - Stored Frame Parsing

    /// Parses an `NSWindow Frame <name>` autosave string.
    ///
    /// AppKit writes `"x y w h screenX screenY screenW screenH "`; only the
    /// first four numbers (the window frame) are used.
    static func parseStoredFrame(_ storedValue: String?) -> NSRect? {
        guard let storedValue else { return nil }

        let components = storedValue
            .split(whereSeparator: { $0.isWhitespace })
            .prefix(4)
            .compactMap { Double($0) }
        guard components.count == 4 else { return nil }

        let rect = NSRect(
            x: components[0],
            y: components[1],
            width: components[2],
            height: components[3]
        )
        guard rect.width > 0, rect.height > 0 else { return nil }
        return rect
    }

    // MARK: - Target Screen Selection

    /// Picks the visible frame a stored frame belongs to.
    ///
    /// The screen whose visible frame contains the stored frame's center wins.
    /// Otherwise `fallbackVisibleFrame` (the screen under the pointer, or the
    /// main screen) is used, and the stored frame is clamped into it.
    static func targetVisibleFrame(
        storedFrame: NSRect?,
        visibleFrames: [NSRect],
        fallbackVisibleFrame: NSRect
    ) -> NSRect {
        guard let storedFrame else { return fallbackVisibleFrame }

        let center = NSPoint(x: storedFrame.midX, y: storedFrame.midY)
        return visibleFrames.first { $0.contains(center) } ?? fallbackVisibleFrame
    }

    // MARK: - Frame Resolution

    /// Returns the window frame to apply explicitly at creation time.
    ///
    /// - No stored frame: the default frame size, clamped into `visibleFrame`
    ///   and centered there.
    /// - Stored height equal to the visible height, while
    ///   `correctsMaxHeight` is true: treated as a frame corrupted by the
    ///   height-growth bug. The height resets to the default height while the
    ///   stored width (also chosen by the user) is kept. Callers gate this
    ///   with a one-time migration flag so a height the user later fills
    ///   intentionally is preserved from then on.
    /// - Stored size larger than the visible frame: clamped into the visible
    ///   frame (size first, then origin so the rect stays fully inside).
    /// - Otherwise: the stored frame, clamped into the visible frame.
    static func frameToApply(
        storedFrame: NSRect?,
        visibleFrame: NSRect,
        defaultFrameSize: NSSize,
        correctsMaxHeight: Bool
    ) -> NSRect {
        let defaultSize = clampedSize(defaultFrameSize, to: visibleFrame.size)
        let defaultFrame = centeredFrame(size: defaultSize, in: visibleFrame)

        guard let storedFrame else { return defaultFrame }

        if correctsMaxHeight,
           abs(storedFrame.height - visibleFrame.height) < heightEqualityTolerance {
            let correctedSize = NSSize(
                width: clampedSize(storedFrame.size, to: visibleFrame.size).width,
                height: defaultSize.height
            )
            return centeredFrame(size: correctedSize, in: visibleFrame)
        }

        let size = clampedSize(storedFrame.size, to: visibleFrame.size)
        let origin = clampedOrigin(
            NSPoint(x: storedFrame.minX, y: storedFrame.minY),
            size: size,
            in: visibleFrame
        )
        return NSRect(origin: origin, size: size)
    }

    // MARK: - Private Helpers

    private static func clampedSize(_ size: NSSize, to maxSize: NSSize) -> NSSize {
        NSSize(
            width: min(max(size.width, 0), max(maxSize.width, 0)),
            height: min(max(size.height, 0), max(maxSize.height, 0))
        )
    }

    private static func centeredFrame(size: NSSize, in visibleFrame: NSRect) -> NSRect {
        NSRect(
            x: visibleFrame.midX - size.width / 2,
            y: visibleFrame.midY - size.height / 2,
            width: size.width,
            height: size.height
        )
    }

    private static func clampedOrigin(
        _ origin: NSPoint,
        size: NSSize,
        in visibleFrame: NSRect
    ) -> NSPoint {
        NSPoint(
            x: min(max(origin.x, visibleFrame.minX), visibleFrame.maxX - size.width),
            y: min(max(origin.y, visibleFrame.minY), visibleFrame.maxY - size.height)
        )
    }
}
