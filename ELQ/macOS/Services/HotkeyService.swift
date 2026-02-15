import Carbon
import Combine
import Foundation

@MainActor
final class HotkeyService: ObservableObject {
    static let shared = HotkeyService()

    // MARK: - Published Properties

    @Published private(set) var hotkeys: [HotkeyType: HotkeyData] = [:]
    @Published private(set) var registeredHotkeys: Set<HotkeyType> = []

    // MARK: - Callbacks

    internal var onActivateApp: (() -> Void)?
    internal var onTranslateSelection: (() -> Void)?
    internal var onCaptureScreen: (() -> Void)?
    internal var onShowHistory: (() -> Void)?
    internal var onSwapLanguages: (() -> Void)?

    // MARK: - Private Properties

    private var hotkeyRefs: [HotkeyType: EventHotKeyRef] = [:]
    private var eventHandlerRef: EventHandlerRef?

    private let hotkeySignature = OSType(0x454C5148) // "ELQH"

    // MARK: - Initialization

    private init() {
        loadAllHotkeys()
        setupEventHandler()
    }

    deinit {
        for ref in hotkeyRefs.values {
            UnregisterEventHotKey(ref)
        }
        if let ref = eventHandlerRef {
            RemoveEventHandler(ref)
        }
    }

    // MARK: - Public Methods

    /// 모든 단축키 로드
    private func loadAllHotkeys() {
        for type in HotkeyType.allCases {
            hotkeys[type] = HotkeyData.load(for: type)
        }
    }

    /// 모든 단축키 등록
    internal func registerAllHotkeys() {
        for type in HotkeyType.allCases {
            registerHotkey(for: type)
        }
    }

    /// 특정 타입의 단축키 등록
    @discardableResult
    internal func registerHotkey(for type: HotkeyType) -> Bool {
        guard let hotkey = hotkeys[type] else { return false }

        // 이미 등록되어 있으면 먼저 해제
        if registeredHotkeys.contains(type) {
            unregisterHotkey(for: type)
        }

        var hotkeyRef: EventHotKeyRef?
        let hotkeyID = EventHotKeyID(signature: hotkeySignature, id: type.hotkeyID)

        let status = RegisterEventHotKey(
            hotkey.keyCode,
            hotkey.modifiers,
            hotkeyID,
            GetApplicationEventTarget(),
            0,
            &hotkeyRef
        )

        if status == noErr, let ref = hotkeyRef {
            hotkeyRefs[type] = ref
            registeredHotkeys.insert(type)
            return true
        }

        return false
    }

    /// 특정 타입의 단축키 해제
    internal func unregisterHotkey(for type: HotkeyType) {
        guard registeredHotkeys.contains(type),
              let ref = hotkeyRefs[type] else { return }

        UnregisterEventHotKey(ref)
        hotkeyRefs.removeValue(forKey: type)
        registeredHotkeys.remove(type)
    }

    /// 모든 단축키 해제
    internal func unregisterAllHotkeys() {
        for type in HotkeyType.allCases {
            unregisterHotkey(for: type)
        }
    }

    /// 단축키 업데이트 및 재등록
    @discardableResult
    internal func updateHotkey(_ newHotkey: HotkeyData, for type: HotkeyType) -> Bool {
        guard newHotkey.isValid else { return false }

        // 기존 단축키 해제
        unregisterHotkey(for: type)

        // 새 단축키 저장
        hotkeys[type] = newHotkey
        newHotkey.save(for: type)

        // 새 단축키 등록
        return registerHotkey(for: type)
    }

    /// 특정 타입 기본값으로 리셋
    @discardableResult
    internal func resetToDefault(for type: HotkeyType) -> Bool {
        HotkeyData.reset(for: type)
        return updateHotkey(type.defaultHotkey, for: type)
    }

    /// 특정 타입의 단축키 표시 문자열
    internal func displayString(for type: HotkeyType) -> String {
        hotkeys[type]?.displayString ?? type.defaultHotkey.displayString
    }

    /// 특정 타입의 단축키 데이터
    internal func hotkey(for type: HotkeyType) -> HotkeyData {
        hotkeys[type] ?? type.defaultHotkey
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

            if status == noErr {
                service.handleHotkeyPressed(id: hotkeyID.id)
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

    private func handleHotkeyPressed(id: UInt32) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            for type in HotkeyType.allCases {
                if type.hotkeyID == id {
                    switch type {
                    case .activateApp:
                        self.onActivateApp?()
                    case .translateSelection:
                        self.onTranslateSelection?()
                    case .captureScreen:
                        self.onCaptureScreen?()
                    case .showHistory:
                        self.onShowHistory?()
                    case .swapLanguages:
                        self.onSwapLanguages?()
                    }
                    break
                }
            }
        }
    }

    private func removeEventHandler() {
        if let ref = eventHandlerRef {
            RemoveEventHandler(ref)
            eventHandlerRef = nil
        }
    }
}

// MARK: - Legacy Compatibility

extension HotkeyService {
    /// 레거시 호환: 현재 활성화 단축키
    internal var currentHotkey: HotkeyData {
        hotkeys[.activateApp] ?? HotkeyType.activateApp.defaultHotkey
    }

    /// 레거시 호환: 단축키 문자열 반환
    internal var hotkeyDisplayString: String {
        displayString(for: .activateApp)
    }

    /// 레거시 호환: 단축키 등록 여부
    internal var isRegistered: Bool {
        registeredHotkeys.contains(.activateApp)
    }

    /// 레거시 호환: 기본 단축키로 등록
    @discardableResult
    internal func registerHotkey() -> Bool {
        registerHotkey(for: .activateApp)
    }

    /// 레거시 호환: 단축키 업데이트
    @discardableResult
    internal func updateHotkey(_ newHotkey: HotkeyData) -> Bool {
        updateHotkey(newHotkey, for: .activateApp)
    }

    /// 레거시 호환: 기본값으로 리셋
    @discardableResult
    internal func resetToDefault() -> Bool {
        resetToDefault(for: .activateApp)
    }

    /// 레거시 호환: onHotkeyPressed
    internal var onHotkeyPressed: (() -> Void)? {
        get { onActivateApp }
        set { onActivateApp = newValue }
    }
}
