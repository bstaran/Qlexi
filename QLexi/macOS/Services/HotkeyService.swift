import AppKit
import Carbon
import Combine
import Foundation
import OSLog

// MARK: - Transient Hotkey Registration

internal struct TransientHotkeyToken: Equatable {
    internal let id: UInt32
}

@MainActor
internal final class TransientHotkeyRegistrationHandle {
    private var unregisterAction: (() -> Void)?

    internal init(unregisterAction: @escaping () -> Void) {
        self.unregisterAction = unregisterAction
    }

    internal func unregister() {
        guard let unregisterAction else { return }
        self.unregisterAction = nil
        unregisterAction()
    }
}

@MainActor
internal protocol TransientHotkeyRegistering {
    func register(
        keyCode: UInt32,
        modifiers: UInt32,
        hotkeyID: EventHotKeyID
    ) -> TransientHotkeyRegistrationHandle?
}

@MainActor
private final class SystemTransientHotkeyRegistrar: TransientHotkeyRegistering {
    func register(
        keyCode: UInt32,
        modifiers: UInt32,
        hotkeyID: EventHotKeyID
    ) -> TransientHotkeyRegistrationHandle? {
        var hotkeyRef: EventHotKeyRef?
        let status = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotkeyID,
            GetApplicationEventTarget(),
            0,
            &hotkeyRef
        )

        guard status == noErr, let hotkeyRef else { return nil }
        return TransientHotkeyRegistrationHandle {
            UnregisterEventHotKey(hotkeyRef)
        }
    }
}

@MainActor
internal final class TransientEscapeHotkeyRegistry {
    private struct Entry {
        let token: TransientHotkeyToken
        let registration: TransientHotkeyRegistrationHandle
        let action: () -> Void
    }

    private let registrar: any TransientHotkeyRegistering
    private let hotkeySignature: OSType
    private var nextID: UInt32
    private var activeEntry: Entry?

    internal init(
        registrar: any TransientHotkeyRegistering,
        hotkeySignature: OSType,
        startingID: UInt32
    ) {
        self.registrar = registrar
        self.hotkeySignature = hotkeySignature
        self.nextID = startingID
    }

    internal func register(action: @escaping () -> Void) -> TransientHotkeyToken? {
        unregisterActive()

        let token = TransientHotkeyToken(id: nextID)
        nextID &+= 1
        let hotkeyID = EventHotKeyID(signature: hotkeySignature, id: token.id)
        guard let registration = registrar.register(
            keyCode: UInt32(kVK_Escape),
            modifiers: 0,
            hotkeyID: hotkeyID
        ) else {
            return nil
        }

        activeEntry = Entry(
            token: token,
            registration: registration,
            action: action
        )
        return token
    }

    internal func unregister(_ token: TransientHotkeyToken) {
        guard activeEntry?.token == token else { return }
        unregisterActive()
    }

    internal func unregisterActive() {
        guard let entry = activeEntry else { return }
        activeEntry = nil
        entry.registration.unregister()
    }

    internal func action(for id: UInt32) -> (() -> Void)? {
        guard activeEntry?.token.id == id else { return nil }
        return activeEntry?.action
    }
}

@MainActor
final class HotkeyService: ObservableObject {
    static let shared = HotkeyService()

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.AB.QLexi",
        category: "HotkeyService"
    )

    // MARK: - Published Properties

    @Published private(set) var hotkeys: [HotkeyType: HotkeyData] = [:]
    @Published private(set) var registeredHotkeys: Set<HotkeyType> = []

    // MARK: - Callbacks

    internal var onActivateApp: (() -> Void)?
    internal var onTranslateSelection: (() -> Void)?
    internal var onCaptureScreen: (() -> Void)?
    internal var onCaptureScreenWithLanguagePicker: (() -> Void)?
    internal var onShowHistory: (() -> Void)?
    internal var onSwapLanguages: (() -> Void)?

    // MARK: - Private Properties

    private var hotkeyRefs: [HotkeyType: EventHotKeyRef] = [:]
    private var eventHandlerRef: EventHandlerRef?
    private let ocrLanguagePickerHotkeyID: UInt32 = 103
    private var ocrLanguagePickerHotkeyRef: EventHotKeyRef?
    private var activeOCRLanguagePickerVariant: HotkeyData?
    private var eventTap: HotkeyEventTap?
    private var dispatchDeduplicator = HotkeyDispatchDeduplicator()
    private var activationObservers: [NSObjectProtocol] = []

    private let hotkeySignature: OSType
    private let transientEscapeHotkeyRegistry: TransientEscapeHotkeyRegistry

    // MARK: - Initialization

    private init() {
        let signature = OSType(0x514C5848) // "QLXH"
        hotkeySignature = signature
        transientEscapeHotkeyRegistry = TransientEscapeHotkeyRegistry(
            registrar: SystemTransientHotkeyRegistrar(),
            hotkeySignature: signature,
            startingID: 1_000
        )
        eventTap = HotkeyEventTap { [weak self] id in
            self?.handleHotkeyPressed(id: id)
        }
        loadAllHotkeys()
        setupEventHandler()
        setupActivationObservers()
    }

    deinit {
        for observer in activationObservers {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            NotificationCenter.default.removeObserver(observer)
        }
        for ref in hotkeyRefs.values {
            UnregisterEventHotKey(ref)
        }
        if let ref = ocrLanguagePickerHotkeyRef {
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

        let carbonRegistered = (status == noErr && hotkeyRef != nil)
        if let ref = hotkeyRef, carbonRegistered {
            hotkeyRefs[type] = ref
        }

        let eventTapActive = type.usesEventTapInterception
            ? (eventTap?.startIfAuthorized() ?? false)
            : false

        if carbonRegistered || eventTapActive {
            registeredHotkeys.insert(type)
            if type == .captureScreen {
                registerOCRLanguagePickerAlternate(for: hotkey)
            }
            if type.usesEventTapInterception {
                syncEventTapBindings()
            }
            if !carbonRegistered {
                Self.logger.debug(
                    "Carbon hotkey \(type.rawValue, privacy: .public) failed (\(status, privacy: .public)); active via CGEventTap"
                )
            }
            return true
        }

        if type.usesEventTapInterception {
            syncEventTapBindings()
        }
        Self.logger.error(
            "Failed to register hotkey \(type.rawValue, privacy: .public) with OSStatus \(status, privacy: .public)"
        )
        return false
    }

    /// 특정 타입의 단축키 해제
    internal func unregisterHotkey(for type: HotkeyType) {
        if let ref = hotkeyRefs.removeValue(forKey: type) {
            UnregisterEventHotKey(ref)
        }
        guard registeredHotkeys.remove(type) != nil else { return }

        if type == .captureScreen {
            unregisterOCRLanguagePickerAlternate()
        }
        if type.usesEventTapInterception {
            syncEventTapBindings()
        }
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

    /// HUD가 보이는 동안에만 modifier 없는 ESC를 등록합니다.
    internal func registerTransientEscape(action: @escaping () -> Void) -> TransientHotkeyToken? {
        transientEscapeHotkeyRegistry.register(action: action)
    }

    /// HUD 종료 시 transient ESC를 즉시 해제합니다.
    internal func unregisterTransientEscape(_ token: TransientHotkeyToken) {
        transientEscapeHotkeyRegistry.unregister(token)
    }

    /// 현재 등록된 번역 관련 단축키만 CGEventTap 바인딩 목록으로 변환합니다.
    internal nonisolated static func makeEventTapBindings(
        hotkeys: [HotkeyType: HotkeyData],
        registeredHotkeys: Set<HotkeyType>,
        ocrLanguagePickerVariant: HotkeyData?,
        ocrLanguagePickerHotkeyID: UInt32
    ) -> [HotkeyBinding] {
        var result: [HotkeyBinding] = []

        if registeredHotkeys.contains(.captureScreen),
           let variant = ocrLanguagePickerVariant {
            result.append(
                HotkeyBinding(
                    id: ocrLanguagePickerHotkeyID,
                    keyCode: variant.keyCode,
                    modifiers: variant.modifiers
                )
            )
        }

        for type in HotkeyType.allCases
        where type.usesEventTapInterception && registeredHotkeys.contains(type) {
            guard let hotkey = hotkeys[type] else { continue }
            result.append(
                HotkeyBinding(
                    id: type.hotkeyID,
                    keyCode: hotkey.keyCode,
                    modifiers: hotkey.modifiers
                )
            )
        }

        return result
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
            guard self.dispatchDeduplicator.shouldDispatch(id: id) else { return }

            if let action = self.transientEscapeHotkeyRegistry.action(for: id) {
                action()
                return
            }

            if id == self.ocrLanguagePickerHotkeyID {
                self.onCaptureScreenWithLanguagePicker?()
                return
            }

            for type in HotkeyType.allCases where type.hotkeyID == id {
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

    // MARK: - Event Tap Synchronization

    private func setupActivationObservers() {
        let workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.ensureEventTapActive()
            }
        }
        let appObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.ensureEventTapActive()
            }
        }
        activationObservers = [workspaceObserver, appObserver]
    }

    private func ensureEventTapActive() {
        let wasRunning = eventTap?.isRunning ?? false
        let isRunning = eventTap?.startIfAuthorized() ?? false
        guard isRunning else { return }

        if !wasRunning {
            for type in HotkeyType.allCases
            where type.usesEventTapInterception && !registeredHotkeys.contains(type) {
                registerHotkey(for: type)
            }
        }
        syncEventTapBindings()
    }

    private func syncEventTapBindings() {
        let bindings = Self.makeEventTapBindings(
            hotkeys: hotkeys,
            registeredHotkeys: registeredHotkeys,
            ocrLanguagePickerVariant: activeOCRLanguagePickerVariant,
            ocrLanguagePickerHotkeyID: ocrLanguagePickerHotkeyID
        )
        eventTap?.updateBindings(bindings)
    }

    // MARK: - OCR Language Picker Alternate

    private func registerOCRLanguagePickerAlternate(for hotkey: HotkeyData) {
        unregisterOCRLanguagePickerAlternate()

        guard let variant = hotkey.languagePickerVariant() else { return }
        activeOCRLanguagePickerVariant = variant

        var hotkeyRef: EventHotKeyRef?
        let hotkeyID = EventHotKeyID(signature: hotkeySignature, id: ocrLanguagePickerHotkeyID)
        let status = RegisterEventHotKey(
            variant.keyCode,
            variant.modifiers,
            hotkeyID,
            GetApplicationEventTarget(),
            0,
            &hotkeyRef
        )

        guard status == noErr, let ref = hotkeyRef else { return }
        ocrLanguagePickerHotkeyRef = ref
    }

    private func unregisterOCRLanguagePickerAlternate() {
        activeOCRLanguagePickerVariant = nil
        guard let ref = ocrLanguagePickerHotkeyRef else { return }
        UnregisterEventHotKey(ref)
        ocrLanguagePickerHotkeyRef = nil
    }

    private func removeEventHandler() {
        if let ref = eventHandlerRef {
            RemoveEventHandler(ref)
            eventHandlerRef = nil
        }
    }
}

// MARK: - Event Tap Eligibility

extension HotkeyType {
    /// 터미널 등 특수 앱에서 CGEventTap 선제 가로채기를 적용할 번역 관련 단축키 여부
    internal nonisolated var usesEventTapInterception: Bool {
        switch self {
        case .translateSelection, .captureScreen:
            return true
        case .activateApp, .showHistory, .swapLanguages:
            return false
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
