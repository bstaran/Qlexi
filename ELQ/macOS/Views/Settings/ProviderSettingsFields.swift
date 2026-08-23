//
//  ProviderSettingsFields.swift
//  ELQ
//

import OSLog
import SwiftUI

// MARK: - Provider Settings Fields

internal struct ProviderSettingsFields: View {
    @Environment(\.theme) private var theme
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "ELQ",
        category: "ProviderSettingsFields"
    )

    internal let provider: AIProvider
    internal let purpose: AIUsagePurpose
    internal let isActive: Bool
    internal let onSettingsChanged: () -> Void
    internal let onConnectionStateChanged: (ProviderConnectionViewState, String?) -> Void

    @State private var apiKey = ""
    @State private var modelName = ""
    @State private var customBaseURL = ""
    @State private var reasoningEffort = ""
    @State private var geminiThinkingConfig = ""
    @State private var connectionState = ProviderConnectionViewState.idle
    @State private var connectionMessage: String?
    @State private var connectionTask: Task<Void, Never>?
    @State private var showAPIKey = false

    internal init(
        provider: AIProvider,
        purpose: AIUsagePurpose = .generalTranslation,
        isActive: Bool,
        onSettingsChanged: @escaping () -> Void = {},
        onConnectionStateChanged: @escaping (ProviderConnectionViewState, String?) -> Void = { _, _ in }
    ) {
        self.provider = provider
        self.purpose = purpose
        self.isActive = isActive
        self.onSettingsChanged = onSettingsChanged
        self.onConnectionStateChanged = onConnectionStateChanged
    }

    /// Flattened Form rows (not a nested VStack) so Configuration matches other settings sections.
    internal var body: some View {
        Group {
            apiKeyField

            modelNameField

            if provider == .ollama {
                baseURLField
            }

            if provider.supportsReasoningEffort {
                reasoningEffortField
            }

            if provider == .gemini {
                thinkingConfigField
            }

            saveButton
        }
        .disabled(!isActive)
        .onAppear {
            loadSettings()
        }
        .onChange(of: provider) { _, _ in
            loadSettings()
        }
        .onChange(of: purpose) { _, _ in
            loadSettings()
        }
        .onDisappear {
            connectionTask?.cancel()
            connectionTask = nil
            showAPIKey = false
            apiKey = ""
        }
    }

    // MARK: - API Key Field

    private var apiKeyField: some View {
        SettingsControlRow(
            title: "API Key",
            description: "Stored securely in your keychain"
        ) {
            HStack(spacing: 8) {
                Group {
                    if showAPIKey {
                        TextField("Enter API key", text: $apiKey)
                    } else {
                        SecureField("Enter API key", text: $apiKey)
                    }
                }
                .textFieldStyle(.roundedBorder)
                .font(.body.monospaced())
                .frame(minWidth: 180, maxWidth: 280)

                Button {
                    showAPIKey.toggle()
                } label: {
                    Image(systemName: showAPIKey ? "eye.slash" : "eye")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(theme.textSecondary)
                .accessibilityLabel(showAPIKey ? "Hide API key" : "Show API key")
                .accessibilityHint("Toggles whether the API key is visible")
                .help(showAPIKey ? "Hide API key" : "Show API key")
            }
        }
    }

    // MARK: - Model Name Field

    private var modelNameField: some View {
        SettingsControlRow(
            title: "Model Name",
            description: "Model identifier used for translation requests"
        ) {
            TextField("Enter model name", text: $modelName)
                .textFieldStyle(.roundedBorder)
                .font(AppTypography.body)
                .frame(minWidth: 180, maxWidth: 280)
        }
    }

    // MARK: - Base URL Field

    private var baseURLField: some View {
        SettingsControlRow(
            title: "Base URL",
            description: "Address of the Ollama server"
        ) {
            TextField("http://localhost:11434", text: $customBaseURL)
                .textFieldStyle(.roundedBorder)
                .font(AppTypography.body)
                .frame(minWidth: 180, maxWidth: 280)
        }
    }

    // MARK: - Reasoning Effort Field

    private var reasoningEffortField: some View {
        SettingsControlRow(
            title: "Reasoning Effort",
            description: "Optional. Sent as reasoning.effort in the request body"
        ) {
            TextField("high", text: $reasoningEffort)
                .textFieldStyle(.roundedBorder)
                .font(AppTypography.body)
                .frame(minWidth: 180, maxWidth: 280)
        }
    }

    // MARK: - Gemini Thinking Field

    private var thinkingConfigField: some View {
        SettingsControlRow(
            title: "Thinking",
            description: "Optional. off, auto, minimal/low/medium/high or a token budget number"
        ) {
            TextField("auto", text: $geminiThinkingConfig)
                .textFieldStyle(.roundedBorder)
                .font(AppTypography.body)
                .frame(minWidth: 180, maxWidth: 280)
        }
    }

    // MARK: - Save Button

    private var saveButton: some View {
        HStack {
            Spacer()

            Button {
                saveAndCheckConnection()
            } label: {
                if connectionState.isBusy {
                    HStack(spacing: 6) {
                        ProgressView()
                            .controlSize(.small)
                        Text("Saving...")
                    }
                } else {
                    Text("Save")
                }
            }
            .disabled(connectionState.isBusy)
            .buttonStyle(.borderedProminent)
        }
        .listRowBackground(Color.clear)
    }

    // MARK: - Private Methods

    private func loadSettings() {
        connectionTask?.cancel()
        connectionTask = nil
        showAPIKey = false
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider)
        apiKey = ProviderSettingsStore.apiKey(for: provider)
        modelName = ProviderSettingsStore.modelName(for: provider, purpose: purpose) ?? ""
        customBaseURL = ProviderSettingsStore.customBaseURL(for: provider)
        reasoningEffort = ProviderSettingsStore.reasoningEffort(for: provider) ?? ""
        geminiThinkingConfig = ProviderSettingsStore.thinkingConfig(for: provider) ?? ""
        connectionState = .idle
        connectionMessage = nil
        notifyConnectionStateChanged()
    }

    private func saveAndCheckConnection() {
        connectionTask?.cancel()
        connectionTask = nil
        guard saveCurrentSettings() else { return }

        ProviderSettingsStore.setConnected(false, for: provider)
        onSettingsChanged()

        connectCurrentAIProvider()
    }

    private func saveCurrentSettings() -> Bool {
        switch ProviderSettingsStore.setApiKey(apiKey, for: provider) {
        case .success:
            ProviderSettingsStore.setModelName(modelName, for: provider, purpose: purpose)

            if provider == .ollama {
                ProviderSettingsStore.setCustomBaseURL(customBaseURL, for: provider)
            }

            if provider.supportsReasoningEffort {
                ProviderSettingsStore.setReasoningEffort(reasoningEffort, for: provider)
            }

            if provider == .gemini {
                ProviderSettingsStore.setThinkingConfig(geminiThinkingConfig, for: provider)
            }

            return true
        case .failure(let error):
            Self.logger.error(
                "Failed to save API key securely: \(error.localizedDescription, privacy: .public)"
            )
            ProviderSettingsStore.setConnected(false, for: provider)
            connectionState = .failed
            connectionMessage = "API 키를 안전하게 저장하지 못했습니다. Keychain 접근을 확인한 후 다시 시도해 주세요."
            notifyConnectionStateChanged()
            onSettingsChanged()
            return false
        }
    }

    private func connectCurrentAIProvider() {
        connectionState = .checking
        connectionMessage = "Saving settings and checking connection..."
        notifyConnectionStateChanged()

        let trimmedAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBaseURL = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        var baseURL: URL?

        if provider == .ollama, trimmedBaseURL.isEmpty == false {
            guard let parsedURL = URL(string: trimmedBaseURL) else {
                ProviderSettingsStore.setConnected(false, for: provider)
                connectionState = .failed
                connectionMessage = "유효하지 않은 Base URL입니다."
                notifyConnectionStateChanged()
                onSettingsChanged()
                return
            }
            baseURL = parsedURL
        }

        let currentProvider = provider

        connectionTask = Task {
            let checker = AIProviderConnectionChecker()

            do {
                let result = try await checker.connect(
                    provider: currentProvider,
                    apiKey: trimmedAPIKey,
                    customBaseURL: baseURL
                )
                guard Task.isCancelled == false else { return }

                ProviderSettingsStore.setConnected(true, for: currentProvider)
                connectionState = .connected
                connectionMessage = result.message
                notifyConnectionStateChanged()
                onSettingsChanged()
            } catch {
                guard Task.isCancelled == false else { return }

                ProviderSettingsStore.setConnected(false, for: currentProvider)
                connectionState = .failed
                connectionMessage = error.localizedDescription
                notifyConnectionStateChanged()
                onSettingsChanged()
            }
        }
    }

    private func notifyConnectionStateChanged() {
        onConnectionStateChanged(connectionState, connectionMessage)
    }
}
