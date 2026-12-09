import ApplicationServices
import Carbon
import CoreGraphics
import Foundation
import OSLog

// MARK: - Hotkey Binding

internal struct HotkeyBinding: Equatable, Sendable {
    internal let id: UInt32
    internal let keyCode: UInt32
    internal let modifiers: UInt32
}

// MARK: - Hotkey Event Matcher

internal enum HotkeyEventMatcher {
    internal static func carbonModifiers(from flags: CGEventFlags) -> UInt32 {
        var modifiers: UInt32 = 0
        if flags.contains(.maskCommand) {
            modifiers |= UInt32(cmdKey)
        }
        if flags.contains(.maskAlternate) {
            modifiers |= UInt32(optionKey)
        }
        if flags.contains(.maskControl) {
            modifiers |= UInt32(controlKey)
        }
        if flags.contains(.maskShift) {
            modifiers |= UInt32(shiftKey)
        }
        return modifiers
    }

    internal static func matchedHotkeyID(
        keyCode: UInt32,
        flags: CGEventFlags,
        bindings: [HotkeyBinding]
    ) -> UInt32? {
        let modifiers = carbonModifiers(from: flags)
        return bindings.first { binding in
            binding.keyCode == keyCode && binding.modifiers == modifiers
        }?.id
    }
}

// MARK: - Hotkey Dispatch Deduplicator

internal struct HotkeyDispatchDeduplicator {
    private let window: Duration
    private var lastDispatchedByID: [UInt32: ContinuousClock.Instant] = [:]

    internal init(window: Duration = .milliseconds(120)) {
        self.window = window
    }

    internal mutating func shouldDispatch(
        id: UInt32,
        now: ContinuousClock.Instant = .now
    ) -> Bool {
        if let last = lastDispatchedByID[id], now - last < window {
            return false
        }
        lastDispatchedByID[id] = now
        return true
    }

    internal mutating func reset() {
        lastDispatchedByID.removeAll()
    }
}

// MARK: - Hotkey Event Tap

/// 세션 레벨 CGEventTap으로 단축키를 선제 가로채기한다.
/// 터미널 앱의 자체 키 처리나 Carbon RegisterEventHotKey 제약(예: Option 단독 단축키)을 보완한다.
@MainActor
internal final class HotkeyEventTap {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.AB.QLexi",
        category: "HotkeyEventTap"
    )

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var bindings: [HotkeyBinding] = []
    private let onHotkeyMatched: (UInt32) -> Void

    internal var isRunning: Bool {
        eventTap != nil
    }

    internal init(onHotkeyMatched: @escaping (UInt32) -> Void) {
        self.onHotkeyMatched = onHotkeyMatched
    }

    deinit {
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
    }

    internal func updateBindings(_ newBindings: [HotkeyBinding]) {
        bindings = newBindings
    }

    /// 접근성 권한이 허용된 경우에만 CGEventTap을 설치하거나 재활성화한다.
    @discardableResult
    internal func startIfAuthorized() -> Bool {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: true)
            return true
        }

        guard AXIsProcessTrusted() else {
            return false
        }

        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue)
        let userInfo = Unmanaged.passUnretained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: Self.eventTapCallback,
            userInfo: userInfo
        ) else {
            Self.logger.warning("Failed to create CGEventTap; continuing with Carbon hotkeys only")
            return false
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        eventTap = tap
        runLoopSource = source
        Self.logger.debug("Started session CGEventTap for global hotkeys")
        return true
    }

    internal func stop() {
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            runLoopSource = nil
        }
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
            eventTap = nil
        }
    }

    // MARK: - Private Callback Handling

    private static let eventTapCallback: CGEventTapCallBack = { _, type, event, userInfo in
        guard let userInfo else {
            return Unmanaged.passUnretained(event)
        }
        let tapController = Unmanaged<HotkeyEventTap>.fromOpaque(userInfo).takeUnretainedValue()
        return MainActor.assumeIsolated {
            tapController.handleEvent(type: type, event: event)
        }
    }

    private func handleEvent(
        type: CGEventType,
        event: CGEvent
    ) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        guard type == .keyDown, !bindings.isEmpty else {
            return Unmanaged.passUnretained(event)
        }

        let keyCode = UInt32(event.getIntegerValueField(.keyboardEventKeycode))
        guard let matchedID = HotkeyEventMatcher.matchedHotkeyID(
            keyCode: keyCode,
            flags: event.flags,
            bindings: bindings
        ) else {
            return Unmanaged.passUnretained(event)
        }

        let isAutorepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
        if !isAutorepeat {
            onHotkeyMatched(matchedID)
        }
        return nil
    }
}
