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
class ScreenCaptureOverlayView: NSView {
    private var startPoint: NSPoint?
    private var currentPoint: NSPoint?
    private var selectionRect: CGRect = .zero

    var onSelectionComplete: ((CGRect) -> Void)?
    var onCancel: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }

    private func setupView() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.withAlphaComponent(0.3).cgColor
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // ESC key
            onCancel?()
        }
    }

    override func mouseDown(with event: NSEvent) {
        startPoint = convert(event.locationInWindow, from: nil)
        currentPoint = startPoint
        selectionRect = .zero
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        currentPoint = convert(event.locationInWindow, from: nil)
        updateSelectionRect()
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        if selectionRect.width > 5 && selectionRect.height > 5 {
            // 화면 좌표계로 변환 (좌하단 원점 -> 좌상단 원점)
            let screenRect = CGRect(
                x: selectionRect.origin.x,
                y: bounds.height - selectionRect.origin.y - selectionRect.height,
                width: selectionRect.width,
                height: selectionRect.height
            )
            onSelectionComplete?(screenRect)
        }
        startPoint = nil
        currentPoint = nil
        selectionRect = .zero
        needsDisplay = true
    }

    private func updateSelectionRect() {
        guard let start = startPoint, let current = currentPoint else { return }

        let x = min(start.x, current.x)
        let y = min(start.y, current.y)
        let width = abs(current.x - start.x)
        let height = abs(current.y - start.y)

        selectionRect = CGRect(x: x, y: y, width: width, height: height)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        guard let context = NSGraphicsContext.current?.cgContext else { return }

        // 반투명 오버레이
        context.setFillColor(NSColor.black.withAlphaComponent(0.4).cgColor)
        context.fill(bounds)

        // 선택 영역이 있을 경우
        if selectionRect.width > 0 && selectionRect.height > 0 {
            // 선택 영역을 투명하게 (클리어)
            context.setBlendMode(.clear)
            context.fill(selectionRect)

            // 블렌드 모드 복원
            context.setBlendMode(.normal)

            // 선택 영역 테두리
            context.setStrokeColor(NSColor.white.cgColor)
            context.setLineWidth(2.0)
            context.stroke(selectionRect)

            // 점선 테두리 (내부)
            let dashPattern: [CGFloat] = [5, 3]
            context.setLineDash(phase: 0, lengths: dashPattern)
            context.setStrokeColor(NSColor.controlAccentColor.cgColor)
            context.setLineWidth(1.0)
            context.stroke(selectionRect.insetBy(dx: 1, dy: 1))

            // 크기 표시
            drawSizeLabel(context: context)
        }

        // 크로스헤어 그리기
        if let current = currentPoint, startPoint == nil {
            drawCrosshair(at: current, in: context)
        }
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

        // 라벨 위치 계산 (선택 영역 하단 중앙)
        var labelX = selectionRect.midX - textSize.width / 2
        var labelY = selectionRect.minY - textSize.height - 5

        // 화면 밖으로 나가지 않도록 조정
        if labelY < 5 {
            labelY = selectionRect.maxY + 5
        }
        if labelX < 5 {
            labelX = 5
        }
        if labelX + textSize.width > bounds.width - 5 {
            labelX = bounds.width - textSize.width - 5
        }

        // 배경 박스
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

        // 텍스트 그리기
        attributedString.draw(at: NSPoint(x: labelX, y: labelY))
    }

    private func drawCrosshair(at point: NSPoint, in context: CGContext) {
        context.setStrokeColor(NSColor.white.withAlphaComponent(0.5).cgColor)
        context.setLineWidth(1.0)
        context.setLineDash(phase: 0, lengths: [])

        // 가로선
        context.move(to: CGPoint(x: 0, y: point.y))
        context.addLine(to: CGPoint(x: bounds.width, y: point.y))

        // 세로선
        context.move(to: CGPoint(x: point.x, y: 0))
        context.addLine(to: CGPoint(x: point.x, y: bounds.height))

        context.strokePath()
    }

    override func mouseMoved(with event: NSEvent) {
        currentPoint = convert(event.locationInWindow, from: nil)
        needsDisplay = true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()

        for trackingArea in trackingAreas {
            removeTrackingArea(trackingArea)
        }

        let options: NSTrackingArea.Options = [.activeAlways, .mouseMoved, .inVisibleRect]
        let trackingArea = NSTrackingArea(rect: bounds, options: options, owner: self, userInfo: nil)
        addTrackingArea(trackingArea)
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

    func startCapture(completion: @escaping (CaptureResult?) -> Void) {
        self.completion = completion

        // 모든 스크린에 오버레이 표시
        for screen in NSScreen.screens {
            let panel = createPanel(for: screen)
            panels.append(panel)
            screenMap[panel] = screen
            panel.makeKeyAndOrderFront(nil)
        }

        // 첫 번째 패널에 포커스
        panels.first?.makeKey()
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
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let overlayView = ScreenCaptureOverlayView(frame: screen.frame)
        overlayView.onSelectionComplete = { [weak self] rect in
            // 스크린 로컬 좌표 (이미 해당 스크린 기준)
            // displayID와 함께 결과 반환
            let result = CaptureResult(rect: rect, displayID: screen.displayID)
            self?.finishCapture(with: result)
        }
        overlayView.onCancel = { [weak self] in
            self?.finishCapture(with: nil)
        }

        panel.contentView = overlayView

        return panel
    }

    private func finishCapture(with result: CaptureResult?) {
        for panel in panels {
            panel.orderOut(nil)
        }
        panels.removeAll()
        screenMap.removeAll()
        completion?(result)
        completion = nil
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
