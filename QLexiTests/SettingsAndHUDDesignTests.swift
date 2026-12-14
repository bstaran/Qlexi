@testable import QLexi
import XCTest

final class SettingsAndHUDDesignTests: XCTestCase {
    func testSettingsTabsUseNativeFormsAndSectionsWithoutCards() throws {
        for path in [
            "QLexi/macOS/Views/Settings/GeneralSettingsView.swift",
            "QLexi/macOS/Views/Settings/AppearanceSettingsView.swift",
            "QLexi/macOS/Views/Settings/ShortcutsSettingsView.swift",
            "QLexi/macOS/Views/Settings/APISettingsView.swift"
        ] {
            let source = try sourceContents(at: path)

            XCTAssertTrue(source.contains("Form {"), path)
            XCTAssertTrue(source.contains("Section"), path)
            XCTAssertFalse(source.contains("SettingsCard"), path)
            XCTAssertTrue(
                source.contains("qlexiSettingsFormStyle(") || source.contains(".qlexiSettingsFormStyle()"),
                "\(path) should use shared flat settings form chrome"
            )
            XCTAssertFalse(
                source.contains(".formStyle(.grouped)"),
                "\(path) should apply grouped style only through qlexiSettingsFormStyle()"
            )
        }
    }

    func testSettingsFormStyleHidesScrollChromeAndKeepsGroupedForm() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/SettingsComponents.swift"
        )

        XCTAssertTrue(source.contains("qlexiSettingsFormStyle"))
        XCTAssertTrue(source.contains(".formStyle(.grouped)"))
        XCTAssertTrue(source.contains(".scrollContentBackground(.hidden)"))
        XCTAssertTrue(source.contains("theme.stageBackground"))
        XCTAssertTrue(source.contains("listRowBackground"))
    }

    func testSettingsWorkspaceFillsWithStageBackgroundNotWindowCard() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/SettingsWorkspace.swift"
        )

        XCTAssertTrue(source.contains("theme.stageBackground"))
        XCTAssertFalse(source.contains("theme.windowBackground"))
    }

    func testSettingsContainerLetsEachFormOwnScrolling() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/SettingsWorkspace.swift"
        )

        XCTAssertFalse(source.contains("ScrollView {"))
        XCTAssertFalse(source.contains("TabView("))
        XCTAssertFalse(source.contains("NavigationSplitView"))
        XCTAssertTrue(source.contains("modalHeader"))
        XCTAssertTrue(source.contains("Text(selectedCategory.title(in: language))"))
        XCTAssertTrue(source.contains("Text(selectedCategory.subtitle(in: language))"))
        XCTAssertTrue(source.contains("Close Settings"))
        XCTAssertFalse(source.contains("Text(\"Settings\")"))
        XCTAssertFalse(source.contains(".pickerStyle(.segmented)"))
        XCTAssertTrue(source.contains("@Binding") || source.contains("Binding<Category>"))
        XCTAssertFalse(source.contains(".frame(width: 720, height: 600)"))
        XCTAssertTrue(source.contains(".frame(maxWidth: .infinity, maxHeight: .infinity)"))
        XCTAssertTrue(source.contains("case general"))
        XCTAssertTrue(source.contains("case appearance"))
        XCTAssertTrue(source.contains("case shortcuts"))
        XCTAssertTrue(source.contains("case api"))
        XCTAssertTrue(source.contains("GeneralSettingsView"))
        XCTAssertTrue(source.contains("AppearanceSettingsView"))
        XCTAssertTrue(source.contains("ShortcutsSettingsView"))
        XCTAssertTrue(source.contains("APISettingsView"))
    }

    func testSettingsWorkspaceShowsAppVersionInsteadOfGeneralFooter() throws {
        let settings = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsWorkspace.swift")
        let sidebar = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsSidebarView.swift")
        let general = try sourceContents(at: "QLexi/macOS/Views/Settings/GeneralSettingsView.swift")

        XCTAssertTrue(settings.contains("CFBundleShortVersionString") || settings.contains("appVersion"))
        XCTAssertTrue(settings.contains("CFBundleVersion") || settings.contains("buildNumber"))
        XCTAssertTrue(
            sidebar.contains("accessibilityLabel(\"App version\")")
                || settings.contains("accessibilityLabel(\"App version\")")
        )
        XCTAssertTrue(sidebar.contains("Qlexi v\\("))
        XCTAssertFalse(general.contains("Qlexi v\\("))
        XCTAssertFalse(general.contains("ELQ v\\("))
    }

    func testSettingsComponentsUseSemanticRowLabelsInsteadOfCustomCards() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/SettingsComponents.swift"
        )

        XCTAssertTrue(source.contains("struct SettingsRowLabel"))
        XCTAssertTrue(source.contains("struct SettingsControlRow"))
        XCTAssertTrue(source.contains("HStack(alignment: .center"))
        XCTAssertTrue(source.contains("typography.font(for: .control, weight: .medium)"))
        XCTAssertTrue(source.contains("typography.supporting"))
        XCTAssertTrue(source.contains("theme.textSecondary"))
        XCTAssertFalse(source.contains(".foregroundStyle(.secondary)"))
        XCTAssertTrue(source.contains("AppSpacing.large") || source.contains("AppSpacing.medium"))
        XCTAssertTrue(source.contains("spacing: 2") || source.contains("AppSpacing.xSmall"))
        XCTAssertFalse(source.contains("struct SettingsCard"))
        XCTAssertFalse(source.contains("struct SidebarMenuItem"))
    }

    func testSettingsRowsPreferThemeTokensOverSystemAccentAndSecondary() throws {
        let api = try sourceContents(at: "QLexi/macOS/Views/Settings/APISettingsView.swift")
        let workspace = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsWorkspace.swift")
        let components = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsComponents.swift")
        let hotkey = try sourceContents(
            at: "QLexi/macOS/Views/Components/HotkeyRecorderView.swift"
        )
        let settingsSidebar = try sourceContents(
            at: "QLexi/macOS/Views/Settings/SettingsSidebarView.swift"
        )

        XCTAssertFalse(api.contains("Color.accentColor"))
        XCTAssertFalse(api.contains("Color.secondary"))
        XCTAssertTrue(api.contains("theme.textSecondary"))
        XCTAssertTrue(workspace.contains("theme.textSecondary"))
        XCTAssertTrue(components.contains("theme.textSecondary"))
        XCTAssertFalse(components.contains("Color.accentColor"))
        XCTAssertTrue(hotkey.contains("theme.brandPrimary"))
        XCTAssertTrue(hotkey.contains("theme.brandPrimaryMuted"))
        XCTAssertFalse(hotkey.contains("Color.accentColor"))
        XCTAssertFalse(settingsSidebar.contains(".tint(theme.brandPrimary)"))
    }

    func testShortcutRecorderUsesAccessibleButtonAndCleansUpMonitor() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/ShortcutsSettingsView.swift"
        )

        XCTAssertTrue(source.contains("Button"))
        XCTAssertTrue(source.contains(".accessibilityLabel("))
        XCTAssertTrue(source.contains(".accessibilityValue("))
        XCTAssertTrue(source.contains(".accessibilityHint("))
        XCTAssertTrue(source.contains(".onDisappear"))
        XCTAssertFalse(source.contains(".onTapGesture"))
    }

    func testSettingsDetailTransitionRespectsReduceMotion() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsWorkspace.swift")
        let normalized = source.filter { !$0.isWhitespace }

        XCTAssertTrue(source.contains("@Environment(\\.accessibilityReduceMotion)"))
        XCTAssertTrue(
            normalized.contains(
                ".animation(AppMotion.sidebarAnimation(" +
                    "reduceMotion:accessibilityReduceMotion)," +
                    "value:selectedCategory)"
            )
        )
    }

    func testShortcutRecorderShowsImmediateRecordingFeedback() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/ShortcutsSettingsView.swift"
        )
        let activeFeedback = try sourceSlice(
            source,
            from: "if isActive {",
            to: "} else if displayText.isEmpty {"
        )
        let accessibilityValue = try sourceSlice(
            source,
            from: ".accessibilityValue(",
            to: ".accessibilityHint("
        )

        XCTAssertTrue(activeFeedback.contains("Press shortcut"))
        XCTAssertTrue(accessibilityValue.contains("isActive ?"))
        XCTAssertTrue(accessibilityValue.contains("Recording"))
        XCTAssertTrue(source.contains("toggleRecording"))
    }

    func testProviderSettingsUseNativeFieldsAndProminentSaveAction() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/ProviderSettingsFields.swift"
        )
        let verifierSource = try sourceContents(
            at: "QLexi/macOS/Views/Settings/ProviderConnectionVerifier.swift"
        )

        XCTAssertFalse(source.contains("SettingsCard"))
        XCTAssertTrue(source.contains("Group {"))
        XCTAssertTrue(source.contains("SettingsControlRow("))
        XCTAssertFalse(source.contains("VStack(alignment: .leading, spacing: 12)"))
        XCTAssertTrue(source.contains("SettingsSaveVerifyRow("))
        XCTAssertTrue(source.contains("connectionVerifier.cancel()"))
        let buttonStyleSource = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/AppButtonStyle.swift"
        )
        XCTAssertTrue(verifierSource.contains(".appButtonStyle(.primary)"))
        XCTAssertTrue(buttonStyleSource.contains(".buttonStyle(.borderedProminent)"))
        XCTAssertTrue(verifierSource.contains(".accessibilityLabel(accessibilityLabel)"))
        XCTAssertTrue(verifierSource.contains("connectionTask?.cancel()"))
    }

    func testProviderSettingsClearSensitiveStateAcrossLifecycle() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/ProviderSettingsFields.swift"
        )
        let verifierSource = try sourceContents(
            at: "QLexi/macOS/Views/Settings/ProviderConnectionVerifier.swift"
        )
        let loadSettings = try sourceSlice(
            source,
            from: "private func loadSettings()",
            to: "private func saveAndCheckConnection()"
        )
        let onDisappear = try sourceSlice(
            source,
            from: ".onDisappear {",
            to: "// MARK: - API Key Field"
        )

        XCTAssertTrue(loadSettings.contains("showAPIKey = false"))
        XCTAssertTrue(loadSettings.contains("connectionVerifier.reset("))
        XCTAssertTrue(onDisappear.contains("connectionVerifier.cancel()"))
        XCTAssertTrue(onDisappear.contains("showAPIKey = false"))
        XCTAssertTrue(onDisappear.contains("apiKey = \"\""))
        XCTAssertTrue(verifierSource.contains("connectionTask?.cancel()"))
        XCTAssertTrue(verifierSource.contains("connectionTask = nil"))
    }

    func testProviderSettingsExposeSecureSaveFailureWithoutConnecting() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/ProviderSettingsFields.swift"
        )
        let storeSource = try sourceContents(
            at: "QLexi/Shared/Models/ProviderSettingsStore.swift"
        )
        let saveAndCheck = try sourceSlice(
            source,
            from: "private func saveAndCheckConnection()",
            to: "private func saveCurrentSettings()"
        )
        let saveCurrentSettings = try sourceSlice(
            source,
            from: "private func saveCurrentSettings()",
            to: "private var currentProviderOptions"
        )

        XCTAssertTrue(saveAndCheck.contains("guard saveCurrentSettings() else { return }"))
        XCTAssertTrue(saveAndCheck.contains("connectCurrentAIProvider()"))
        XCTAssertTrue(saveCurrentSettings.contains("switch ProviderSettingsStore.save(snapshot)"))
        XCTAssertTrue(saveCurrentSettings.contains("case .failure"))
        XCTAssertTrue(saveCurrentSettings.contains("ProviderSettingsStore.setConnected(false"))
        XCTAssertTrue(saveCurrentSettings.contains("connectionVerifier.reportFailure("))
        XCTAssertTrue(saveCurrentSettings.contains("ProviderSettingsErrorMessage.keychainSaveFailed"))
        XCTAssertTrue(saveCurrentSettings.contains("ProviderSettingsErrorMessage.missingModelName"))
        XCTAssertTrue(saveCurrentSettings.contains("onSettingsChanged()"))
        XCTAssertTrue(saveCurrentSettings.contains("return false"))
        XCTAssertTrue(storeSource.contains("guard case .success = keyResult else"))
    }

    func testOpenRouterSettingsRequireModelNameBeforeSaving() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/OpenRouterSettingsFields.swift"
        )
        let saveCurrentSettings = try sourceSlice(
            source,
            from: "private func saveCurrentSettings()",
            to: "private func connectOpenRouter()"
        )

        XCTAssertTrue(saveCurrentSettings.contains("ProviderSettingsErrorMessage.missingModelName"))
        XCTAssertTrue(saveCurrentSettings.contains("connectionVerifier.reportFailure("))
        XCTAssertTrue(saveCurrentSettings.contains("ProviderSettingsStore.setConnected(false, for: .openrouter)"))
    }

    func testOpenRouterSettingsExposeReasoningEffortField() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/OpenRouterSettingsFields.swift"
        )

        XCTAssertTrue(source.contains("SettingsReasoningEffortRow(text: $reasoningEffort)"))
        XCTAssertTrue(source.contains("reasoningEffort = snapshot.reasoningEffort"))
        XCTAssertTrue(source.contains("options: .openRouter(options: options, reasoningEffort: reasoningEffort)"))
    }

    func testGeneralSettingsPreserveQuickAccessAndStorageContracts() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/GeneralSettingsView.swift"
        )

        for key in [
            "launchAtLogin",
            "showInMenuBar",
            "enableStreaming",
            "directTranslationDisplayMode",
            "directTranslationAutoDismissEnabled",
            "directTranslationAutoDismissDelay",
            "directPrimaryLanguage",
            "directSecondaryLanguage",
            "ocrRecognitionPreset",
            "ocrTranslationTargetLanguage"
        ] {
            XCTAssertTrue(source.contains("@AppStorage(\"\(key)\")"), key)
        }

        XCTAssertTrue(source.contains("Quick Access Display"))
        XCTAssertTrue(source.contains("isFloatingHUDMode"))
        XCTAssertTrue(source.contains(".disabled(!isFloatingHUDMode)"))
        XCTAssertTrue(
            source.contains(".disabled(!isFloatingHUDMode || !directTranslationAutoDismissEnabled)")
        )

        // Primary/Secondary use SettingsControlRow + menu picker like other Form rows
        XCTAssertFalse(source.contains("Picker(\"Primary\""))
        XCTAssertFalse(source.contains("Picker(\"Secondary\""))
        XCTAssertTrue(source.contains("en: \"Primary\""))
        XCTAssertTrue(source.contains("en: \"Secondary\""))
        XCTAssertTrue(source.contains("SettingsControlRow("))
        XCTAssertTrue(source.contains("MenuPicker("))
        XCTAssertFalse(source.contains(".pickerStyle(.menu)"))

        // OCR Translation mirrors Primary/Secondary SettingsControlRow + menu picker pattern
        XCTAssertTrue(source.contains("en: \"OCR Translation\""))
        XCTAssertFalse(source.contains("Picker(\"Recognition Language\""))
        XCTAssertFalse(source.contains("Picker(\"Translation Target\""))
        XCTAssertTrue(source.contains("en: \"Recognition Language\""))
        XCTAssertTrue(source.contains("en: \"Translation Target\""))
        XCTAssertTrue(source.contains("OCRRecognitionPreset.allCases"))
        XCTAssertTrue(source.contains("LanguageConstants.targetOptions"))
        XCTAssertTrue(source.contains("OCRRecognitionPreset.default.rawValue"))
        XCTAssertTrue(source.contains("@AppStorage(AppLanguage.storageKey)"))
    }

    func testLaunchAtLoginFailureRollsBackAndShowsDismissibleError() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/GeneralSettingsView.swift"
        )
        let updateMethod = try sourceSlice(
            source,
            from: "private func setLaunchAtLogin",
            to: "private var quickAccessDescription"
        )

        XCTAssertTrue(source.contains("@State private var launchAtLoginError: String?"))
        XCTAssertTrue(source.contains("@State private var isRevertingLaunchAtLogin = false"))
        XCTAssertTrue(source.contains(".onChange(of: launchAtLogin) { oldValue, newValue in"))
        XCTAssertTrue(source.contains("setLaunchAtLogin(enabled: newValue, previousValue: oldValue)"))
        XCTAssertTrue(updateMethod.contains("guard isRevertingLaunchAtLogin == false else"))
        XCTAssertTrue(updateMethod.contains("isRevertingLaunchAtLogin = true"))
        XCTAssertTrue(updateMethod.contains("launchAtLogin = previousValue"))
        XCTAssertTrue(updateMethod.contains("launchAtLoginError ="))
        XCTAssertTrue(source.contains("if let launchAtLoginError"))
        XCTAssertTrue(source.contains("SettingsCalloutBanner("))
        XCTAssertTrue(source.contains("launchAtLoginError = nil"))
        XCTAssertTrue(source.contains("Dismiss launch at login error"))
    }

    func testAPISettingsExposeStatusStripSyncedWithConnectionBusyState() throws {
        let apiSource = try sourceContents(
            at: "QLexi/macOS/Views/Settings/APISettingsView.swift"
        )
        let fieldsSource = try sourceContents(
            at: "QLexi/macOS/Views/Settings/ProviderSettingsFields.swift"
        )
        let verifierSource = try sourceContents(
            at: "QLexi/macOS/Views/Settings/ProviderConnectionVerifier.swift"
        )
        let statusStrip = try sourceSlice(
            apiSource,
            from: "private var statusStrip",
            to: "// MARK: - Private Methods"
        )
        let saveButton = try sourceSlice(
            verifierSource,
            from: "internal struct SettingsSaveVerifyButton",
            to: "internal struct SettingsSaveVerifyRow"
        )

        XCTAssertTrue(apiSource.contains("Status") || apiSource.contains("statusStrip"))
        XCTAssertTrue(apiSource.contains("Connected") || apiSource.contains("Not connected"))
        XCTAssertTrue(apiSource.contains("Saving") || apiSource.contains("isBusy"))
        XCTAssertTrue(
            fieldsSource.contains("onConnectionStateChanged")
            || fieldsSource.contains("onBusyChanged")
            || fieldsSource.contains("onSettingsChanged")
        )
        XCTAssertTrue(apiSource.contains("Coming soon") || apiSource.contains("coming soon"))

        let badgeSource = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/Badge.swift"
        )
        let buttonStyleSource = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/AppButtonStyle.swift"
        )

        // Status header: badge + message (Badge primitive renders Capsule / ProgressView)
        XCTAssertTrue(
            statusStrip.contains("statusBadge") && apiSource.contains("Badge("),
            "API status header should use Badge primitive"
        )
        XCTAssertTrue(badgeSource.contains("Capsule()"))
        XCTAssertTrue(badgeSource.contains("ProgressView()"))
        XCTAssertTrue(statusStrip.contains("statusTitle") || apiSource.contains("statusTitle"))
        XCTAssertTrue(
            apiSource.contains("statusTone")
                && badgeSource.contains("theme.statusSuccess")
                && badgeSource.contains("theme.statusError")
        )
        XCTAssertTrue(
            apiSource.contains("if let connectionMessage")
                || statusStrip.contains("connectionMessage"),
            "connectionMessage should gate supporting text when non-idle"
        )
        XCTAssertTrue(
            apiSource.contains("connectionState.isBusy")
                || apiSource.contains("connectionState == .failed")
                || apiSource.contains("case .failed")
                || apiSource.contains(".failed"),
            "status header should branch busy/failed/connected"
        )

        // Reduce motion / AppMotion on status changes
        XCTAssertTrue(apiSource.contains("@Environment(\\.accessibilityReduceMotion)"))
        XCTAssertTrue(
            apiSource.contains("AppMotion.stateChangeAnimation")
                || apiSource.contains("AppMotion.sidebarAnimation")
        )

        // Save busy craft
        XCTAssertTrue(saveButton.contains("ProgressView"))
        XCTAssertTrue(saveButton.contains("isBusy") || saveButton.contains("Saving"))
        XCTAssertTrue(saveButton.contains(".appButtonStyle(.primary)"))
        XCTAssertTrue(buttonStyleSource.contains(".buttonStyle(.borderedProminent)"))
        XCTAssertTrue(fieldsSource.contains("SettingsSaveVerifyRow("))
        XCTAssertTrue(fieldsSource.contains("onConnectionStateChanged"))

        // Structural contracts
        XCTAssertTrue(apiSource.contains("Form {"))
        XCTAssertTrue(apiSource.contains("Section"))
        XCTAssertFalse(apiSource.contains("SettingsCard"))
        XCTAssertFalse(fieldsSource.contains("SettingsCard"))

        // ProviderProfileRow drops per-row connection check icon and keeps status in accessibilityValue
        let profileRow = try sourceSlice(
            apiSource,
            from: "private func profileListRow(",
            to: "private var syncSection"
        )
        XCTAssertFalse(profileRow.contains("checkmark.circle.fill"))
        XCTAssertTrue(profileRow.contains("typography.control"))
        XCTAssertTrue(profileRow.contains(".accessibilityValue("))
    }

    func testAPISettingsPreserveProviderSelectionAndStorageContracts() throws {
        let apiSource = try sourceContents(
            at: "QLexi/macOS/Views/Settings/APISettingsView.swift"
        )
        let profileFieldsSource = try sourceContents(
            at: "QLexi/macOS/Views/Settings/ProviderProfileSettingsFields.swift"
        )
        let storeSource = try sourceContents(
            at: "QLexi/Shared/Models/AIProviderProfileStore.swift"
        )

        XCTAssertTrue(apiSource.contains("@AppStorage(\"apiProvider\")"))
        XCTAssertTrue(apiSource.contains("@AppStorage(\"ocrApiProvider\")"))
        XCTAssertTrue(apiSource.contains("editingPurpose"))
        XCTAssertTrue(apiSource.contains("AIUsagePurpose.allCases"))
        XCTAssertTrue(apiSource.contains("AIProviderProfileStore.isConnected"))
        XCTAssertTrue(apiSource.contains("ensureSelectableProfile()"))
        XCTAssertTrue(apiSource.contains("resetDeletedProfile"))
        XCTAssertTrue(apiSource.contains("ProviderProfileSettingsFields("))
        XCTAssertTrue(profileFieldsSource.contains("AIProviderProfileStore.upsert("))
        XCTAssertTrue(profileFieldsSource.contains("AIProviderProfileStore.setApiKey("))
        XCTAssertTrue(profileFieldsSource.contains("AIProviderProfileStore.setConnected("))
        XCTAssertTrue(profileFieldsSource.contains(".onChange(of: profile.id)"))
        XCTAssertFalse(profileFieldsSource.contains(".onChange(of: profile)"))

        for apiName in [
            "migrateLegacySettingsIfNeeded(",
            "func apiKey(",
            "func setApiKey(",
            "func latestAPIKey(",
            "func upsert(",
            "func delete("
        ] {
            XCTAssertTrue(storeSource.contains(apiName), apiName)
        }
    }

    func testProviderApiKeyReadDoesNotFallbackToUserDefaults() throws {
        let source = try sourceContents(
            at: "QLexi/Shared/Models/ProviderSettingsStore.swift"
        )
        let apiKeyRead = try sourceSlice(
            source,
            from: "static func apiKey(",
            to: "@discardableResult"
        )

        XCTAssertTrue(apiKeyRead.contains("keychain: any KeychainStoring"))
        XCTAssertTrue(apiKeyRead.contains("keychain.load"))
        XCTAssertFalse(apiKeyRead.contains("UserDefaults"))
        XCTAssertFalse(apiKeyRead.contains("legacyKey"))
        XCTAssertFalse(apiKeyRead.contains("value(for:"))
    }

    func testDirectTranslationLayoutDefinesReadableHUDMetrics() {
        XCTAssertEqual(DirectTranslationLayout.width, 320)
        XCTAssertEqual(DirectTranslationLayout.minimumHeight, 96)
        XCTAssertEqual(DirectTranslationLayout.maximumHeight, 340)
        XCTAssertEqual(DirectTranslationLayout.actionSize, 28)
    }

    func testDirectTranslationHUDUsesSharedReadableLayoutAndSemanticStyling() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/DirectTranslationView.swift")
        let iconButton = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/IconButton.swift"
        )
        let menuPicker = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/MenuPicker.swift"
        )

        XCTAssertTrue(source.contains(".frame(width: DirectTranslationLayout.width)"))
        XCTAssertTrue(source.contains("minHeight: DirectTranslationLayout.minimumHeight"))
        XCTAssertTrue(source.contains("maxHeight: DirectTranslationLayout.maximumHeight"))
        XCTAssertTrue(source.contains("IconButton("))
        XCTAssertTrue(source.contains("MenuPicker("))
        XCTAssertTrue(source.contains("InlineStatus."))
        XCTAssertTrue(iconButton.contains("AppLayout.controlMedium"))
        XCTAssertTrue(source.contains("typography.body"))
        XCTAssertTrue(source.contains("typography.supporting"))
        XCTAssertTrue(iconButton.contains("theme.textPrimary"))
        XCTAssertTrue(menuPicker.contains(".accessibilityLabel(title)"))
        XCTAssertTrue(source.contains("AppMotion.opacityTransition"))
        XCTAssertFalse(source.contains(".foregroundColor(theme.primaryColor)"))
        XCTAssertFalse(source.contains("panel.setFrame"))
        XCTAssertFalse(source.contains("struct HUDIconButton"))
    }

    func testDirectTranslationHUDUsesSharedDesignTokensAndKoreanChrome() throws {
        let view = try sourceContents(at: "QLexi/macOS/Views/DirectTranslationView.swift")
        let iconButton = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/IconButton.swift"
        )
        let layout = try sourceContents(
            at: "QLexi/macOS/Views/Components/DirectTranslationLayout.swift"
        )
        let floatingSurface = try sourceContents(
            at: "QLexi/macOS/Views/Components/Theme/FloatingSurface.swift"
        )

        XCTAssertTrue(view.contains("AppSpacing"))
        XCTAssertTrue(view.contains(".floatingSurface()"))
        XCTAssertTrue(
            iconButton.contains("theme.primaryColor") || iconButton.contains("theme.brandPrimary"),
            "HUD chrome should accent with brand primary"
        )
        XCTAssertTrue(floatingSurface.contains("AppRadius.medium"))
        XCTAssertTrue(floatingSurface.contains("theme.hudBackground"))
        XCTAssertTrue(layout.contains("AppSpacing.medium") || layout.contains("AppSpacing.small"))

        XCTAssertTrue(view.contains("번역 취소"))
        XCTAssertTrue(view.contains("원문 보기"))
        XCTAssertTrue(view.contains("원문 숨기기"))
        XCTAssertTrue(view.contains("번역 읽기"))
        XCTAssertTrue(view.contains("번역 복사"))
        XCTAssertTrue(view.contains("메인 창에서 열기"))
        XCTAssertTrue(view.contains("닫기"))
        XCTAssertTrue(view.contains("고정 해제") || view.contains("계속 열기"))
        XCTAssertTrue(view.contains("Cancel translation"))
        XCTAssertTrue(view.contains("Speak translation"))
        XCTAssertTrue(view.contains("Copy translation"))
        XCTAssertTrue(view.contains("Open in main window"))

        // HUD has no word-save action today; do not invent a save UI here.
        XCTAssertFalse(view.contains("addWordReturningResult"))
    }

    func testDirectTranslationHUDPinButtonTogglesAndReportsState() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/DirectTranslationView.swift")
        let pinButton = try sourceSlice(
            source,
            from: "if allowsPin {",
            to: "if showResultActions"
        )

        XCTAssertTrue(source.contains("@State private var isPinned = false"))
        XCTAssertTrue(source.contains("var onPinChange: (Bool) -> Void"))
        XCTAssertFalse(source.contains("var onPin: () -> Void"))
        XCTAssertTrue(pinButton.contains("isPinned ? \"pin.fill\" : \"pin\""))
        XCTAssertTrue(pinButton.contains("고정 해제"))
        XCTAssertTrue(pinButton.contains("계속 열기"))

        let toggleIndex = try XCTUnwrap(pinButton.range(of: "isPinned.toggle()")?.lowerBound)
        let callbackIndex = try XCTUnwrap(pinButton.range(of: "onPinChange(isPinned)")?.lowerBound)
        XCTAssertLessThan(toggleIndex, callbackIndex)
    }

    func testDirectTranslationHUDOriginalTextButtonTogglesVisibilityAndReportsState() throws {
        let viewSource = try sourceContents(at: "QLexi/macOS/Views/DirectTranslationView.swift")
        let controllerSource = try sourceContents(
            at: "QLexi/macOS/Views/Components/DirectTranslationController.swift"
        )
        let originalButton = try sourceSlice(
            viewSource,
            from: "if canShowOriginalText {",
            to: "\"speaker.wave.2\""
        )

        XCTAssertTrue(viewSource.contains("if showsOriginalTextSection {"))
        XCTAssertTrue(viewSource.contains("var onOriginalTextVisibilityChange: (Bool) -> Void"))
        XCTAssertTrue(
            originalButton.contains(
                "viewModel.isOriginalTextExpanded ? \"doc.plaintext.fill\" : \"doc.plaintext\""
            )
        )
        XCTAssertTrue(originalButton.contains("원문 숨기기"))
        XCTAssertTrue(originalButton.contains("원문 보기"))
        XCTAssertTrue(originalButton.contains("toggleOriginalText()"))
        XCTAssertTrue(controllerSource.contains("onOriginalTextVisibilityChange:"))
        XCTAssertTrue(controllerSource.contains("handleOriginalTextVisibilityChange("))
    }

    func testDirectTranslationPanelAppliesMeasuredHUDBoundsWithoutChangingDismissPolicy() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/DirectTranslationController.swift"
        )
        let panelSource = try sourceContents(
            at: "QLexi/macOS/Views/Components/DirectTranslationPanel.swift"
        )
        let createPanel = try sourceSlice(
            source,
            from: "private func createPanel(",
            to: "private func positionNearCursor"
        )
        let positionPanel = try sourceSlice(
            source,
            from: "private func positionNearCursor",
            to: "private func updatePanelFrame"
        )
        let updatePanel = try sourceSlice(
            source,
            from: "private func updatePanelFrame(",
            to: "private func setupDismissMonitors"
        )
        let dismissMonitors = try sourceSlice(
            source,
            from: "private func setupDismissMonitors",
            to: "private func isScreenPointOutsidePanel"
        )

        XCTAssertTrue(createPanel.contains("onContentSizeChange:"))
        XCTAssertTrue(createPanel.contains("updatePanelFrame("))
        XCTAssertTrue(createPanel.contains("measuredPanelHeight: size.height"))
        XCTAssertTrue(positionPanel.contains("panelAnchorLocation = NSEvent.mouseLocation"))
        XCTAssertTrue(positionPanel.contains("updatePanelFrame("))
        XCTAssertTrue(updatePanel.contains("DirectTranslationPanelLayout.resolvedPanelHeight"))
        XCTAssertTrue(updatePanel.contains("panel.setContentSize"))
        XCTAssertTrue(updatePanel.contains("DirectTranslationPanelLayout.frame("))
        XCTAssertTrue(updatePanel.contains("panel.setFrame(frame, display: true)"))

        XCTAssertTrue(source.contains("panel.level = .screenSaver"))
        XCTAssertTrue(source.contains("panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]"))
        XCTAssertTrue(dismissMonitors.contains("NSEvent.addGlobalMonitorForEvents"))
        XCTAssertTrue(dismissMonitors.contains("NSEvent.addLocalMonitorForEvents"))
        XCTAssertTrue(dismissMonitors.contains("NSWorkspace.didActivateApplicationNotification"))
        XCTAssertTrue(source.contains("manualUntilFocusChanges") || panelSource.contains("manualUntilFocusChanges"))
        XCTAssertTrue(source.contains("setPinned"))
        XCTAssertTrue(source.contains("HUDPresentationSession"))
        XCTAssertTrue(
            source.contains("autoDismissSettings") || panelSource.contains("autoDismissSettings")
        )
    }

    func testMainSidebarKeepsNativeListAndImprovesSettingsAccessibility() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/MainSidebarView.swift"
        )

        XCTAssertTrue(source.contains(".listStyle(.sidebar)"))
        XCTAssertTrue(source.contains("typography.control"))
        XCTAssertTrue(source.contains("MainNavigation.settingsItem"))
        XCTAssertTrue(source.contains(".accessibilityHint("))
        XCTAssertTrue(source.contains("List(selection: primarySelection)"))
        XCTAssertTrue(source.contains("settingsFooter"))
        XCTAssertTrue(source.contains("selectedTab = settings.tab"))
        XCTAssertFalse(source.contains("openSettings()"))
    }

    func testCustomProviderSettingsAllowNameEditsAndSaveThem() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/CustomProviderSettingsFields.swift"
        )
        let loadSettings = try sourceSlice(
            source,
            from: "private func loadSettings()",
            to: "private func saveAndCheckConnection()"
        )
        let saveCurrentSettings = try sourceSlice(
            source,
            from: "private func saveCurrentSettings()",
            to: "private func connectCurrentProvider()"
        )

        XCTAssertTrue(source.contains("@State private var name = \"\""))
        XCTAssertTrue(source.contains("en: \"Name\""))
        XCTAssertTrue(source.contains("en: \"My Provider\""))
        XCTAssertTrue(source.contains("text: $name"))
        XCTAssertTrue(loadSettings.contains("name = provider.name"))
        XCTAssertTrue(saveCurrentSettings.contains("updatedProvider.name = name"))
        XCTAssertTrue(saveCurrentSettings.contains("CustomOpenAIProviderStore.upsert(updatedProvider)"))
    }

    func testCustomProviderSettingsReloadOnlyWhenProviderIdentityChanges() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/CustomProviderSettingsFields.swift"
        )

        XCTAssertTrue(source.contains(".onChange(of: provider.id)"))
        XCTAssertFalse(source.contains(".onChange(of: provider)"))
    }

    func testCustomProviderSettingsChangeReloadsPickerEntries() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Settings/APISettingsView.swift"
        )
        let settingsChanged = try sourceSlice(
            source,
            from: "ProviderProfileSettingsFields(",
            to: "onConnectionStateChanged:"
        )
        let providerAdded = try sourceSlice(
            source,
            from: "onProfileAdded: { profile, apiKey in",
            to: "connectAddedProfile(profile, apiKey: apiKey)"
        )
        let providerDeleted = try sourceSlice(
            source,
            from: "onProfileDeleted: { id in",
            to: "settingsRefreshToken += 1"
        )

        XCTAssertTrue(settingsChanged.contains("reloadProfiles()"))
        XCTAssertTrue(settingsChanged.contains("settingsRefreshToken += 1"))
        XCTAssertTrue(providerAdded.contains("reloadProfiles()"))
        XCTAssertTrue(providerDeleted.contains("reloadProfiles()"))
    }

    func testAddedCustomProviderConnectionIsParentOwnedAndCancelledWhenInvalidated() throws {
        let settingsSource = try sourceContents(
            at: "QLexi/macOS/Views/Settings/APISettingsView.swift"
        )
        let addSheetSource = try sourceContents(
            at: "QLexi/macOS/Views/Settings/AddProviderProfileSheet.swift"
        )
        let selectionChange = try sourceSlice(
            settingsSource,
            from: "private func handleProviderSelectionChange()",
            to: "private func ensureSelectableProfile()"
        )
        let deletionStarted = try sourceSlice(
            settingsSource,
            from: "onProfileDeletionStarted: { id in",
            to: "}"
        )
        let connect = try sourceSlice(
            settingsSource,
            from: "private func connectAddedProfile(",
            to: "private func cancelConnection("
        )

        XCTAssertTrue(settingsSource.contains("@State private var connectionTask: Task<Void, Never>?"))
        XCTAssertTrue(selectionChange.contains("cancelConnection()"))
        XCTAssertTrue(settingsSource.contains("connectionTask?.cancel()"))
        XCTAssertTrue(settingsSource.contains(".onDisappear {"))
        XCTAssertTrue(deletionStarted.contains("cancelConnection(for: id)"))
        XCTAssertTrue(addSheetSource.contains("onProfileAdded: (AIProviderProfile, String) -> Void"))
        XCTAssertFalse(addSheetSource.contains("Task {"))
        XCTAssertTrue(connect.contains("await Task.yield()"))
        XCTAssertTrue(connect.contains("guard Task.isCancelled == false"))
        XCTAssertTrue(connect.contains("AIProviderProfileStore.profile(id: profileID) != nil"))
        XCTAssertTrue(connect.contains("selectedProviderRaw.wrappedValue == expectedSelection"))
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

    private func sourceSlice(_ source: String, from start: String, to end: String) throws -> Substring {
        let startIndex = try XCTUnwrap(source.range(of: start)?.lowerBound)
        let endIndex = try XCTUnwrap(source.range(of: end, range: startIndex..<source.endIndex)?.lowerBound)
        return source[startIndex..<endIndex]
    }
}

extension SettingsAndHUDDesignTests {
    func testDirectTranslationHUDActionsKeepHelpAndAccessibilityContracts() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/DirectTranslationView.swift")
        let actions = String(try sourceSlice(
            source,
            from: "private var actionButtons: some View {",
            to: "// MARK: - Actions"
        )) + "// MARK: - Actions"
        let contracts = [
            (icon: "xmark.circle", help: "번역 취소", action: "viewModel.cancelRequest()"),
            (icon: "speaker.wave.2", help: "번역 읽기", action: "speakTranslation()"),
            (icon: "doc.on.doc", help: "번역 복사", action: "viewModel.copyToClipboard()"),
            (icon: "arrow.up.left.and.arrow.down.right", help: "메인 창에서 열기", action: "onExpand()"),
            (icon: "xmark", help: "닫기", action: "onDismiss()")
        ]

        XCTAssertEqual(actions.components(separatedBy: "IconButton(").count - 1, contracts.count + 2)
        XCTAssertFalse(source.contains("struct HUDIconButton"))
        XCTAssertTrue(actions.contains("IconButtonGroup {"))
        XCTAssertTrue(actions.contains(".padding(.horizontal, -AppSpacing.xSmall)"))

        let expandIndex = try XCTUnwrap(actions.range(of: "onExpand()")?.lowerBound)
        let spacerIndex = try XCTUnwrap(actions.range(of: "Spacer(")?.lowerBound)
        let closeIndex = try XCTUnwrap(actions.range(of: "onDismiss()")?.lowerBound)
        XCTAssertLessThan(expandIndex, spacerIndex)
        XCTAssertLessThan(spacerIndex, closeIndex)
        for (index, contract) in contracts.enumerated() {
            let nextMarker = index + 1 < contracts.count
                ? "\"\(contracts[index + 1].icon)\""
                : "// MARK: - Actions"
            let buttonCall = try sourceSlice(
                actions,
                from: "\"\(contract.icon)\"",
                to: nextMarker
            )

            XCTAssertTrue(buttonCall.contains("ko: \"\(contract.help)\""), contract.icon)
            XCTAssertTrue(buttonCall.contains(contract.action), contract.icon)
        }

        let button = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/IconButton.swift"
        )
        XCTAssertTrue(button.contains(".help(helpText)"))
        XCTAssertTrue(button.contains(".accessibilityLabel(accessibilityLabelText)"))
    }

    func testMainSidebarPreservesNativeSelectionWiring() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/MainSidebarView.swift"
        )
        let navigation = String(try sourceSlice(
            source,
            from: "List(selection: primarySelection) {",
            to: ".listStyle(.sidebar)"
        ))

        XCTAssertTrue(navigation.contains("List(selection: primarySelection)"))
        XCTAssertTrue(navigation.contains("MainNavigation.primaryItems"))
        XCTAssertTrue(navigation.contains(".tag(item.tab)"))
        XCTAssertFalse(navigation.contains("MainNavigation.settingsItem"))
        XCTAssertTrue(source.contains("settingsFooter"))
        XCTAssertFalse(source.contains("onSelectItem"))
        XCTAssertFalse(source.contains(".onChange(of: selectedTab)"))
    }
}
