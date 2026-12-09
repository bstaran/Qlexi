//
//  AIProviderProfileStore.swift
//  QLexi
//

import Foundation
import OSLog

// MARK: - AI Provider Profile Store Error

internal enum AIProviderProfileStoreError: LocalizedError, Equatable {
    case emptyName
    case duplicateName
    case emptyModel
    case invalidBaseURL
    case notFound

    internal var errorDescription: String? {
        switch self {
        case .emptyName:
            return L10n.text(ko: "이름을 입력해 주세요.", en: "Please enter a name.")
        case .duplicateName:
            return L10n.text(
                ko: "같은 이름의 프로바이더가 이미 있습니다.",
                en: "A provider with this name already exists."
            )
        case .emptyModel:
            return L10n.text(ko: "모델 이름을 입력해 주세요.", en: "Please enter a model name.")
        case .invalidBaseURL:
            return L10n.text(ko: "유효하지 않은 Base URL입니다.", en: "Invalid Base URL.")
        case .notFound:
            return L10n.text(ko: "프로바이더를 찾을 수 없습니다.", en: "Provider not found.")
        }
    }
}

// MARK: - AI Provider Profile Store

internal enum AIProviderProfileStore {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "QLexi",
        category: "AIProviderProfileStore"
    )

    private static let profilesKey = "aiProviderProfiles.v1"
    private static let migrationKey = "aiProviderProfileMigration.v1"

    // MARK: - Registry

    internal static func all(defaults: UserDefaults = .standard) -> [AIProviderProfile] {
        guard let data = defaults.data(forKey: profilesKey) else { return [] }
        return (try? JSONDecoder().decode([AIProviderProfile].self, from: data)) ?? []
    }

    internal static func profile(id: UUID, defaults: UserDefaults = .standard) -> AIProviderProfile? {
        all(defaults: defaults).first { $0.id == id }
    }

    internal static func upsert(
        _ profile: AIProviderProfile,
        defaults: UserDefaults = .standard
    ) throws {
        let normalized = try normalize(profile)

        var profiles = all(defaults: defaults)
        let hasDuplicateName = profiles.contains { existing in
            existing.id != normalized.id
                && existing.name.caseInsensitiveCompare(normalized.name) == .orderedSame
        }
        guard !hasDuplicateName else {
            throw AIProviderProfileStoreError.duplicateName
        }

        if let index = profiles.firstIndex(where: { $0.id == normalized.id }) {
            profiles[index] = normalized
        } else {
            profiles.append(normalized)
        }

        let data = try JSONEncoder().encode(profiles)
        defaults.set(data, forKey: profilesKey)
    }

    internal static func delete(
        id: UUID,
        defaults: UserDefaults = .standard,
        keychain: any KeychainStoring = KeychainManager.shared
    ) {
        var profiles = all(defaults: defaults)
        profiles.removeAll { $0.id == id }

        if let data = try? JSONEncoder().encode(profiles) {
            defaults.set(data, forKey: profilesKey)
        } else {
            defaults.removeObject(forKey: profilesKey)
        }

        _ = setApiKey("", for: id, keychain: keychain)
        defaults.removeObject(forKey: connectedKey(for: id))
    }

    // MARK: - API Key (Keychain Only)

    internal static func apiKey(
        for id: UUID,
        keychain: any KeychainStoring = KeychainManager.shared
    ) -> String {
        (try? keychain.load(for: apiKeyKey(for: id))) ?? ""
    }

    @discardableResult
    internal static func setApiKey(
        _ value: String,
        for id: UUID,
        keychain: any KeychainStoring = KeychainManager.shared
    ) -> Result<Void, Error> {
        let key = apiKeyKey(for: id)

        do {
            if value.isEmpty {
                try keychain.delete(for: key)
            } else {
                try keychain.save(value, for: key)
            }
            return .success(())
        } catch {
            logger.error("Keychain save failed: \(error.localizedDescription, privacy: .public)")
            return .failure(error)
        }
    }

    /// Returns the most recently updated non-empty API key for the given template.
    internal static func latestAPIKey(
        for template: AIProviderTemplate,
        defaults: UserDefaults = .standard,
        keychain: any KeychainStoring = KeychainManager.shared
    ) -> String {
        let matching = all(defaults: defaults)
            .filter { $0.template == template }
            .sorted { $0.updatedAt > $1.updatedAt }

        for profile in matching {
            let key = apiKey(for: profile.id, keychain: keychain)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if key.isEmpty == false {
                return key
            }
        }
        return ""
    }

    // MARK: - Connection Status

    internal static func isConnected(id: UUID, defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: connectedKey(for: id))
    }

    internal static func setConnected(_ value: Bool, id: UUID, defaults: UserDefaults = .standard) {
        defaults.set(value, forKey: connectedKey(for: id))
    }

    // MARK: - Validation

    internal nonisolated static func validateOllamaBaseURL(_ string: String) -> URL? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host,
              host.isEmpty == false else {
            return nil
        }
        return url
    }

    // MARK: - Legacy Migration

    internal static func migrateLegacySettingsIfNeeded(
        defaults: UserDefaults = .standard,
        keychain: any KeychainStoring = KeychainManager.shared
    ) {
        guard defaults.bool(forKey: migrationKey) == false else { return }

        var profiles = all(defaults: defaults)
        var builtInGeneralIDs: [AIProvider: UUID] = [:]
        var builtInOCRIDs: [AIProvider: UUID] = [:]
        var customIDs: [UUID: UUID] = [:]

        migrateBuiltInProviders(
            into: &profiles,
            generalIDs: &builtInGeneralIDs,
            ocrIDs: &builtInOCRIDs,
            defaults: defaults,
            keychain: keychain
        )
        migrateCustomProviders(
            into: &profiles,
            customIDs: &customIDs,
            defaults: defaults,
            keychain: keychain
        )

        if profiles.isEmpty == false, let data = try? JSONEncoder().encode(profiles) {
            defaults.set(data, forKey: profilesKey)
        }

        remapLegacySelection(
            key: TranslationPreferences.Keys.apiProvider,
            builtInMap: builtInGeneralIDs,
            customMap: customIDs,
            fallbackProfileID: profiles.first?.id,
            defaults: defaults
        )
        if defaults.string(forKey: TranslationPreferences.Keys.ocrApiProvider) != nil {
            remapLegacySelection(
                key: TranslationPreferences.Keys.ocrApiProvider,
                builtInMap: builtInOCRIDs.isEmpty ? builtInGeneralIDs : builtInOCRIDs,
                customMap: customIDs,
                fallbackProfileID: profiles.first?.id,
                defaults: defaults
            )
        }

        defaults.set(true, forKey: migrationKey)
    }

    // MARK: - Private Helpers

    private static func normalize(_ profile: AIProviderProfile) throws -> AIProviderProfile {
        var normalized = profile
        normalized.name = profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
        normalized.modelName = profile.modelName.trimmingCharacters(in: .whitespacesAndNewlines)

        guard normalized.name.isEmpty == false else {
            throw AIProviderProfileStoreError.emptyName
        }
        guard normalized.modelName.isEmpty == false else {
            throw AIProviderProfileStoreError.emptyModel
        }

        let trimmedBaseURL = profile.baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        switch profile.template {
        case .customOpenAI:
            guard let validated = CustomOpenAIProviderStore.validateBaseURL(trimmedBaseURL) else {
                throw AIProviderProfileStoreError.invalidBaseURL
            }
            normalized.baseURL = validated.absoluteString
        case .ollama:
            if trimmedBaseURL.isEmpty == false {
                guard let validated = validateOllamaBaseURL(trimmedBaseURL) else {
                    throw AIProviderProfileStoreError.invalidBaseURL
                }
                normalized.baseURL = validated.absoluteString
            } else {
                normalized.baseURL = ""
            }
        default:
            normalized.baseURL = ""
        }

        let trimmedEffort = profile.reasoningEffort?.trimmingCharacters(in: .whitespacesAndNewlines)
        normalized.reasoningEffort = (profile.template.supportsReasoningEffort && trimmedEffort?.isEmpty == false)
            ? trimmedEffort
            : nil

        let trimmedThinking = profile.geminiThinkingConfig?.trimmingCharacters(in: .whitespacesAndNewlines)
        normalized.geminiThinkingConfig = (profile.template.supportsGeminiThinking && trimmedThinking?.isEmpty == false)
            ? trimmedThinking
            : nil

        if profile.template.supportsOpenRouterOptions == false {
            normalized.openRouterRoutingMode = nil
            normalized.openRouterPreferredProviders = []
        } else {
            normalized.openRouterRoutingMode = profile.openRouterRoutingMode ?? .balanced
            normalized.openRouterPreferredProviders = profile.openRouterPreferredProviders
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { $0.isEmpty == false }
        }

        return normalized
    }

    private static func migrateBuiltInProviders(
        into profiles: inout [AIProviderProfile],
        generalIDs: inout [AIProvider: UUID],
        ocrIDs: inout [AIProvider: UUID],
        defaults: UserDefaults,
        keychain: any KeychainStoring
    ) {
        let now = Date()

        for provider in AIProvider.settingsSelectableProviders {
            let general = ProviderSettingsStore.load(
                for: provider,
                purpose: .generalTranslation,
                defaults: defaults,
                keychain: keychain
            )
            let ocr = ProviderSettingsStore.load(
                for: provider,
                purpose: .ocrTranslation,
                defaults: defaults,
                keychain: keychain
            )

            let apiKey = general.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
            let generalModel = general.modelName.trimmingCharacters(in: .whitespacesAndNewlines)
            let ocrModel = ocr.modelName.trimmingCharacters(in: .whitespacesAndNewlines)
            let isConnected = ProviderSettingsStore.isConnected(for: provider, defaults: defaults)

            guard apiKey.isEmpty == false || generalModel.isEmpty == false || ocrModel.isEmpty == false else {
                continue
            }

            let primaryModel = generalModel.isEmpty ? ocrModel : generalModel
            guard primaryModel.isEmpty == false else { continue }

            let generalProfile = makeMigratedProfile(
                name: uniqueName(provider.displayName, existing: profiles),
                provider: provider,
                modelName: primaryModel,
                snapshot: general,
                timestamp: now
            )
            profiles.append(generalProfile)
            if apiKey.isEmpty == false {
                _ = setApiKey(apiKey, for: generalProfile.id, keychain: keychain)
            }
            if isConnected {
                setConnected(true, id: generalProfile.id, defaults: defaults)
            }
            generalIDs[provider] = generalProfile.id

            if ocrModel.isEmpty == false && ocrModel != primaryModel {
                let ocrProfile = makeMigratedProfile(
                    name: uniqueName("\(provider.displayName) (OCR)", existing: profiles),
                    provider: provider,
                    modelName: ocrModel,
                    snapshot: ocr,
                    timestamp: now
                )
                profiles.append(ocrProfile)
                if apiKey.isEmpty == false {
                    _ = setApiKey(apiKey, for: ocrProfile.id, keychain: keychain)
                }
                if isConnected {
                    setConnected(true, id: ocrProfile.id, defaults: defaults)
                }
                ocrIDs[provider] = ocrProfile.id
            } else {
                ocrIDs[provider] = generalProfile.id
            }
        }
    }

    private static func migrateCustomProviders(
        into profiles: inout [AIProviderProfile],
        customIDs: inout [UUID: UUID],
        defaults: UserDefaults,
        keychain: any KeychainStoring
    ) {
        for custom in CustomOpenAIProviderStore.all(defaults: defaults) {
            if profiles.contains(where: { $0.id == custom.id }) {
                customIDs[custom.id] = custom.id
                continue
            }

            let profile = AIProviderProfile(
                id: custom.id,
                name: uniqueName(custom.name, existing: profiles),
                template: .customOpenAI,
                modelName: custom.modelName,
                baseURL: custom.baseURL,
                reasoningEffort: custom.reasoningEffort,
                createdAt: custom.createdAt,
                updatedAt: custom.updatedAt
            )
            profiles.append(profile)
            let key = CustomOpenAIProviderStore.apiKey(for: custom.id, keychain: keychain)
            if key.isEmpty == false {
                _ = setApiKey(key, for: profile.id, keychain: keychain)
            }
            if CustomOpenAIProviderStore.isConnected(id: custom.id, defaults: defaults) {
                setConnected(true, id: profile.id, defaults: defaults)
            }
            customIDs[custom.id] = profile.id
        }
    }

    private static func makeMigratedProfile(
        name: String,
        provider: AIProvider,
        modelName: String,
        snapshot: ProviderSettingsSnapshot,
        timestamp: Date
    ) -> AIProviderProfile {
        let template = AIProviderTemplate(builtInProvider: provider)
        let effort = snapshot.reasoningEffort.trimmingCharacters(in: .whitespacesAndNewlines)
        let thinking = snapshot.geminiThinkingConfig.trimmingCharacters(in: .whitespacesAndNewlines)
        return AIProviderProfile(
            name: name,
            template: template,
            modelName: modelName,
            baseURL: provider == .ollama ? snapshot.customBaseURL : "",
            reasoningEffort: effort.isEmpty ? nil : effort,
            geminiThinkingConfig: thinking.isEmpty ? nil : thinking,
            openRouterRoutingMode: provider == .openrouter ? snapshot.openRouterOptions.routingMode : nil,
            openRouterPreferredProviders: provider == .openrouter ? snapshot.openRouterOptions.preferredProviders : [],
            createdAt: timestamp,
            updatedAt: timestamp
        )
    }

    private static func remapLegacySelection(
        key: String,
        builtInMap: [AIProvider: UUID],
        customMap: [UUID: UUID],
        fallbackProfileID: UUID?,
        defaults: UserDefaults
    ) {
        guard let raw = defaults.string(forKey: key),
              let selection = AIProviderSelection(rawValue: raw) else {
            return
        }

        switch selection {
        case .profile:
            return
        case .builtIn(let provider):
            if let mappedID = builtInMap[provider] ?? fallbackProfileID {
                defaults.set(AIProviderSelection.profile(mappedID).rawValue, forKey: key)
            }
        case .custom(let id):
            if let mappedID = customMap[id] ?? fallbackProfileID {
                defaults.set(AIProviderSelection.profile(mappedID).rawValue, forKey: key)
            }
        }
    }

    private static func uniqueName(_ base: String, existing: [AIProviderProfile]) -> String {
        let trimmed = base.trimmingCharacters(in: .whitespacesAndNewlines)
        let candidate = trimmed.isEmpty ? "AI Provider" : trimmed
        let existingNames = Set(existing.map { $0.name.lowercased() })
        if existingNames.contains(candidate.lowercased()) == false {
            return candidate
        }
        var suffix = 2
        while existingNames.contains("\(candidate) \(suffix)".lowercased()) {
            suffix += 1
        }
        return "\(candidate) \(suffix)"
    }

    private static func apiKeyKey(for id: UUID) -> String {
        "apiKey.profile.\(id.uuidString)"
    }

    private static func connectedKey(for id: UUID) -> String {
        "providerConnected.profile.\(id.uuidString)"
    }
}
