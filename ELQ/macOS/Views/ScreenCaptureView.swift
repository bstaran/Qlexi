import Cocoa
import SwiftUI

// MARK: - CaptureResult
/// 캡처 결과를 담는 구조체 (rect + displayID)
struct CaptureResult {
    let rect: CGRect
    let displayID: CGDirectDisplayID
}

// MARK: - NSScreen Extension for displayID
extension NSScreen {
    var displayID: CGDirectDisplayID {
        guard let screenNumber = deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return CGMainDisplayID()
        }
        return CGDirectDisplayID(screenNumber.uint32Value)
    }
}

// MARK: - ScreenCaptureOverlayView (NSView)
/// 투명 오버레이 위에서 드래그 영역을 표시한다.
/// 전체 화면 딤·전역 십자선 선 그리기는 사용하지 않는다 (커서는 crosshair).
class ScreenCaptureOverlayView: NSView {
    private var startPoint: NSPoint?
    private var currentPoint: NSPoint?
    private var selectionRect: CGRect = .zero

    var onSelectionComplete: ((CGRect) -> Void)?
    var onCancel: (() -> Void)?

    /// 불투명 버퍼가 화면을 가리지 않도록 non-opaque 유지.
    override var isOpaque: Bool { false }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }

    private func setupView() {
        // 레이어 백킹 전체 화면 버퍼가 검정으로 남는 경우를 피한다.
        wantsLayer = false
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // ESC
            onCancel?()
        }
    }

    // MARK: - Selection API (이벤트 모니터 / 뷰 핸들러 공용)

    func beginSelection(at pointInView: NSPoint) {
        startPoint = pointInView
        currentPoint = pointInView
        selectionRect = .zero
        needsDisplay = true
    }

    func updateSelection(at pointInView: NSPoint) {
        currentPoint = pointInView
        updateSelectionRect()
        needsDisplay = true
    }

    /// 선택이 확정되면 true. 너무 작으면 false를 반환하고 상태를 리셋한다.
    @discardableResult
    func endSelection() -> Bool {
        defer {
            startPoint = nil
            currentPoint = nil
            selectionRect = .zero
            needsDisplay = true
        }

        guard selectionRect.width > 5, selectionRect.height > 5 else {
            return false
        }

        // 화면 좌표계로 변환 (좌하단 원점 -> 좌상단 원점, 해당 스크린 로컬)
        let screenRect = CGRect(
            x: selectionRect.origin.x,
            y: bounds.height - selectionRect.origin.y - selectionRect.height,
            width: selectionRect.width,
            height: selectionRect.height
        )
        onSelectionComplete?(screenRect)
        return true
    }

    func cancelSelection() {
        onCancel?()
    }

    var isSelecting: Bool {
        startPoint != nil
    }

    // MARK: - View mouse handlers (모니터가 이벤트를 소비하지 못한 경우 대비)

    override func mouseDown(with event: NSEvent) {
        beginSelection(at: convert(event.locationInWindow, from: nil))
    }

    override func mouseDragged(with event: NSEvent) {
        updateSelection(at: convert(event.locationInWindow, from: nil))
    }

    override func mouseUp(with event: NSEvent) {
        _ = endSelection()
    }

    // MARK: - Private

    private func updateSelectionRect() {
        guard let start = startPoint, let current = currentPoint else { return }

        let x = min(start.x, current.x)
        let y = min(start.y, current.y)
        let width = abs(current.x - start.x)
        let height = abs(current.y - start.y)

        selectionRect = CGRect(x: x, y: y, width: width, height: height)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }

        // 버퍼 기본값(불투명 검정)을 알파 0으로 비운 뒤 선택 UI만 그린다.
        context.clear(bounds)

        guard selectionRect.width > 0, selectionRect.height > 0 else { return }

        // brandPrimary #0D9488 — AppKit stroke (matches ThemeColors.brandPrimary)
        let brandPrimary = NSColor(srgbRed: 13 / 255, green: 148 / 255, blue: 136 / 255, alpha: 1)

        context.setStrokeColor(brandPrimary.cgColor)
        context.setLineWidth(2.0)
        context.setLineDash(phase: 0, lengths: [])
        context.stroke(selectionRect)

        let dashPattern: [CGFloat] = [5, 3]
        context.setLineDash(phase: 0, lengths: dashPattern)
        context.setStrokeColor(brandPrimary.withAlphaComponent(0.85).cgColor)
        context.setLineWidth(1.0)
        context.stroke(selectionRect.insetBy(dx: 1, dy: 1))

        drawSizeLabel(context: context)
    }

    private func drawSizeLabel(context: CGContext) {
        let width = Int(selectionRect.width)
        let height = Int(selectionRect.height)
        let sizeText = "\(width) × \(height)"

        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .medium),
            .foregroundColor: NSColor.white,
            .backgroundColor: NSColor.black.withAlphaComponent(0.7)
        ]

        let attributedString = NSAttributedString(string: " \(sizeText) ", attributes: attributes)
        let textSize = attributedString.size()

        var labelX = selectionRect.midX - textSize.width / 2
        var labelY = selectionRect.minY - textSize.height - 5

        if labelY < 5 {
            labelY = selectionRect.maxY + 5
        }
        if labelX < 5 {
            labelX = 5
        }
        if labelX + textSize.width > bounds.width - 5 {
            labelX = bounds.width - textSize.width - 5
        }

        let labelRect = CGRect(
            x: labelX - 4,
            y: labelY - 2,
            width: textSize.width + 8,
            height: textSize.height + 4
        )

        context.setFillColor(NSColor.black.withAlphaComponent(0.75).cgColor)
        let path = CGPath(roundedRect: labelRect, cornerWidth: 4, cornerHeight: 4, transform: nil)
        context.addPath(path)
        context.fillPath()

        attributedString.draw(at: NSPoint(x: labelX, y: labelY))
    }
}

// MARK: - ScreenCapturePanel
class ScreenCapturePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: - ScreenCaptureController
class ScreenCaptureController {
    private var panels: [ScreenCapturePanel] = []
    private var screenMap: [ScreenCapturePanel: NSScreen] = [:]
    private var completion: ((CaptureResult?) -> Void)?
    private var localEventMonitor: Any?
    private var selectionOverlay: ScreenCaptureOverlayView?
    private var isCaptureSessionActive = false

    func startCapture(completion: @escaping (CaptureResult?) -> Void) {
        self.completion = completion
        isCaptureSessionActive = true

        // 메뉴바 앱이 inactive여도 첫 드래그부터 입력을 받도록 활성화
        NSApp.activate(ignoringOtherApps: true)

        for screen in NSScreen.screens {
            let panel = createPanel(for: screen)
            panels.append(panel)
            screenMap[panel] = screen
            panel.orderFront(nil)
        }

        focusPanelUnderMouse()
        // 투명 패널에서 cursor rect / push 스택이 무시되는 경우가 있어 set + 이동 시 재적용
        applySelectionCursor()
        installLocalEventMonitor()
    }

    private func createPanel(for screen: NSScreen) -> ScreenCapturePanel {
        let panel = ScreenCapturePanel(
            contentRect: screen.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.level = .screenSaver
        panel.isOpaque = false
        panel.backgroundColor = NSColor(calibratedWhite: 0, alpha: 0)
        panel.hasShadow = false
        panel.ignoresMouseEvents = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.acceptsMouseMovedEvents = true
        panel.animationBehavior = .none
        panel.alphaValue = 1.0
        // 시스템 cursor rect가 crosshair set 을 덮어쓰지 않도록 비활성화
        panel.disableCursorRects()

        let overlayView = ScreenCaptureOverlayView(
            frame: NSRect(origin: .zero, size: screen.frame.size)
        )
        overlayView.onSelectionComplete = { [weak self] rect in
            let result = CaptureResult(rect: rect, displayID: screen.displayID)
            self?.finishCapture(with: result)
        }
        overlayView.onCancel = { [weak self] in
            self?.finishCapture(with: nil)
        }

        panel.contentView = overlayView
        panel.isOpaque = false
        panel.backgroundColor = NSColor(calibratedWhite: 0, alpha: 0)

        return panel
    }

    private func focusPanelUnderMouse() {
        let mouseLocation = NSEvent.mouseLocation
        let targetPanel = panels.first { $0.frame.contains(mouseLocation) } ?? panels.first
        targetPanel?.makeKeyAndOrderFront(nil)
        if let overlay = targetPanel?.contentView as? ScreenCaptureOverlayView {
            targetPanel?.makeFirstResponder(overlay)
        }
        applySelectionCursor()
    }

    /// 영역 선택 모드 커서 (macOS 스크린샷 영역 선택과 동일한 crosshair)
    private func applySelectionCursor() {
        guard isCaptureSessionActive else { return }
        NSCursor.crosshair.set()
    }

    private func restoreDefaultCursor() {
        NSCursor.arrow.set()
    }

    private func installLocalEventMonitor() {
        localEventMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [
                .leftMouseDown,
                .leftMouseDragged,
                .leftMouseUp,
                .mouseMoved,
                .rightMouseDown,
                .keyDown
            ]
        ) { [weak self] event in
            guard let self else { return event }
            return self.handleLocalEvent(event)
        }
    }

    private func removeLocalEventMonitor() {
        if let localEventMonitor {
            NSEvent.removeMonitor(localEventMonitor)
            self.localEventMonitor = nil
        }
    }

    private func handleLocalEvent(_ event: NSEvent) -> NSEvent? {
        // 마우스 이동·드래그 중에도 crosshair 유지 (다른 앱/시스템이 커서를 되돌리는 것 방지)
        switch event.type {
        case .mouseMoved, .leftMouseDown, .leftMouseDragged, .leftMouseUp, .rightMouseDown:
            applySelectionCursor()
        default:
            break
        }

        if event.type == .keyDown {
            if event.keyCode == 53 {
                finishCapture(with: nil)
                return nil
            }
            return event
        }

        if event.type == .mouseMoved {
            return event
        }

        let screenPoint = screenPoint(for: event)

        switch event.type {
        case .leftMouseDown:
            guard let (panel, overlay) = panelAndOverlay(containing: screenPoint) else {
                return event
            }
            panel.makeKey()
            panel.makeFirstResponder(overlay)
            let localPoint = overlay.convert(panel.convertPoint(fromScreen: screenPoint), from: nil)
            selectionOverlay = overlay
            overlay.beginSelection(at: localPoint)
            return nil

        case .leftMouseDragged:
            guard let overlay = selectionOverlay ?? panelAndOverlay(containing: screenPoint)?.overlay,
                  let panel = overlay.window as? ScreenCapturePanel else {
                return event
            }
            let localPoint = overlay.convert(panel.convertPoint(fromScreen: screenPoint), from: nil)
            let clamped = clamp(localPoint, to: overlay.bounds)
            overlay.updateSelection(at: clamped)
            return nil

        case .leftMouseUp:
            guard let overlay = selectionOverlay else {
                return event
            }
            selectionOverlay = nil
            _ = overlay.endSelection()
            return nil

        default:
            return event
        }
    }

    private func screenPoint(for event: NSEvent) -> NSPoint {
        if let window = event.window {
            return window.convertPoint(toScreen: event.locationInWindow)
        }
        return NSEvent.mouseLocation
    }

    private func panelAndOverlay(containing screenPoint: NSPoint) -> (panel: ScreenCapturePanel, overlay: ScreenCaptureOverlayView)? {
        for panel in panels {
            guard panel.frame.contains(screenPoint),
                  let overlay = panel.contentView as? ScreenCaptureOverlayView else {
                continue
            }
            return (panel, overlay)
        }
        return nil
    }

    private func clamp(_ point: NSPoint, to bounds: NSRect) -> NSPoint {
        NSPoint(
            x: min(max(point.x, bounds.minX), bounds.maxX),
            y: min(max(point.y, bounds.minY), bounds.maxY)
        )
    }

    private func finishCapture(with result: CaptureResult?) {
        isCaptureSessionActive = false
        removeLocalEventMonitor()
        restoreDefaultCursor()
        selectionOverlay = nil

        for panel in panels {
            panel.orderOut(nil)
        }
        panels.removeAll()
        screenMap.removeAll()

        let completion = self.completion
        self.completion = nil
        completion?(result)
    }
}

// MARK: - SwiftUI Wrapper
struct ScreenCaptureButton: View {
    let onCapture: (CaptureResult) -> Void

    @State private var captureController: ScreenCaptureController?

    var body: some View {
        Button(action: startCapture) {
            Label("화면 영역 선택", systemImage: "rectangle.dashed")
        }
    }

    private func startCapture() {
        let controller = ScreenCaptureController()
        captureController = controller

        controller.startCapture { result in
            if let result = result {
                onCapture(result)
            }
            captureController = nil
        }
    }
}

// MARK: - Preview
#Preview {
    ScreenCaptureButton { result in
        #if DEBUG
        print("Selected rect: \(result.rect), displayID: \(result.displayID)")
        #endif
    }
    .padding()
}
