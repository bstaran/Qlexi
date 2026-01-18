import Carbon
import Combine
import Foundation

final class HotkeyService: ObservableObject {
    static let shared = HotkeyService()

    @Published private(set) var isRegistered = false

    var onHotkeyPressed: (() -> Void)?

    private var hotkeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?

    // 기본 단축키: ⌘+Shift+E
    private let defaultKeyCode: UInt32 = UInt32(kVK_ANSI_E)
    private let defaultModifiers: UInt32 = UInt32(cmdKey | shiftKey)

    private let hotkeyID = EventHotKeyID(signature: OSType(0x454C5148), id: 1) // "ELQH"

    private init() {
        setupEventHandler()
    }

    deinit {
        unregisterHotkey()
        removeEventHandler()
    }

    // MARK: - Public Methods

    func registerHotkey(
        keyCode: UInt32? = nil,
        modifiers: UInt32? = nil
    ) -> Bool {
        guard !isRegistered else { return true }

        let key = keyCode ?? defaultKeyCode
        let mods = modifiers ?? defaultModifiers

        let status = RegisterEventHotKey(
            key,
            mods,
            hotkeyID,
            GetApplicationEventTarget(),
            0,
            &hotkeyRef
        )

        if status == noErr {
            isRegistered = true
            return true
        }

        return false
    }

    func unregisterHotkey() {
        guard isRegistered, let ref = hotkeyRef else { return }

        UnregisterEventHotKey(ref)
        hotkeyRef = nil
        isRegistered = false
    }

    // MARK: - Private Methods

    private func setupEventHandler() {
        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let handler: EventHandlerUPP = { _, event, userData -> OSStatus in
            guard let userData = userData else { return OSStatus(eventNotHandledErr) }

            let service = Unmanaged<HotkeyService>.fromOpaque(userData).takeUnretainedValue()

            var hotkeyID = EventHotKeyID()
            let status = GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotkeyID
            )

            if status == noErr && hotkeyID.id == service.hotkeyID.id {
                DispatchQueue.main.async {
                    service.onHotkeyPressed?()
                }
            }

            return noErr
        }

        let userData = Unmanaged.passUnretained(self).toOpaque()

        InstallEventHandler(
            GetApplicationEventTarget(),
            handler,
            1,
            &eventSpec,
            userData,
            &eventHandlerRef
        )
    }

    private func removeEventHandler() {
        if let ref = eventHandlerRef {
            RemoveEventHandler(ref)
            eventHandlerRef = nil
        }
    }
}

// MARK: - Convenience Extensions

extension HotkeyService {
    /// 단축키 문자열 반환 (예: "⌘⇧E")
    var hotkeyDisplayString: String {
        "⌘⇧E"
    }

    /// 기본 단축키로 등록
    @discardableResult
    func registerDefaultHotkey() -> Bool {
        registerHotkey()
    }
}
