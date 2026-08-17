//
//  OpenRouterSettingsFields.swift
//  ELQ
//

import OSLog
import SwiftUI

// MARK: - OpenRouter Settings Fields

internal struct OpenRouterSettingsFields: View {
    @Environment(\.theme) private var theme

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "ELQ",
        category: "OpenRouterSettingsFields"
    )

    internal let purpose: AIUsagePurpose
    internal let isActive: Bool
    internal let onSettingsChanged: () -> Void
    internal let onConnectionStateChanged: (ProviderConnectionViewState, String?) -> Void

    @State private var apiKey = ""
    @State private var modelID = ""
    @State private var routingMode: OpenRouterRoutingMode = .balanced
    @State private var preferredProvidersRaw = ""
    @State private var connectionState = ProviderConnectionViewState.idle
    @State private var connectionMessage: String?
    @State private var connectionTask: Task<Void, Never>?
    @State private var showAPIKey = false

    internal init(
        purpose: AIUsagePurpose = .generalTranslation,
        isActive: Bool,
        onSettingsChanged: @escaping () -> Void = {},
        onConnectionStateChanged: @escaping (ProviderConnectionViewState, String?) -> Void = { _, _ in }
    ) {
        self.purpose = purpose
        self.isActive = isActive
        self.onSettingsChanged = onSettingsChanged
        self.onConnectionStateChanged = onConnectionStateChanged
    }

    internal var body: some View {
        Group {
            apiKeyField
            modelIDField
            routingModeField
            preferredProvidersField
            saveButton
        }
        .disabled(!isActive)
        .onAppear {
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

    // MARK: - Fields

    private var apiKeyField: some View {
        SettingsControlRow(
            title: "API Key",
            description: "OpenRouter key from Credits. Stored in keychain"
        ) {
            HStack(spacing: 8) {
                Group {
                    if showAPIKey {
                        TextField("sk-or-...", text: $apiKey)
                    } else {
                        SecureField("sk-or-...", text: $apiKey)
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
                .help(showAPIKey ? "Hide API key" : "Show API key")
            }
        }
    }

    private var modelIDField: some View {
        SettingsControlRow(
            title: "Model ID",
            description: "OpenRouter slug in author/model form"
        ) {
            TextField("author/model", text: $modelID)
                .textFieldStyle(.roundedBorder)
                .font(.body.monospaced())
                .frame(minWidth: 180, maxWidth: 280)
        }
    }

    private var routingModeField: some View {
        SettingsControlRow(
            title: "Routing",
            description: routingMode.detail
        ) {
            Picker("", selection: $routingMode) {
                ForEach(OpenRouterRoutingMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .fixedSize()
        }
    }

    private var preferredProvidersField: some View {
        SettingsControlRow(
            title: "Preferred Providers",
            description: "Optional pinned upstream slugs, comma-separated"
        ) {
            TextField("groq, cerebras", text: $preferredProvidersRaw)
                .textFieldStyle(.roundedBorder)
                .font(.body.monospaced())
                .frame(minWidth: 180, maxWidth: 280)
        }
    }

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
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: .openrouter)
        apiKey = ProviderSettingsStore.apiKey(for: .openrouter)
        modelID = ProviderSettingsStore.modelName(for: .openrouter, purpose: purpose) ?? ""
        routingMode = ProviderSettingsStore.openRouterRoutingMode()
        preferredProvidersRaw = OpenRouterRequestOptions.preferredProvidersRaw(
            from: ProviderSettingsStore.openRouterPreferredProviders()
        )
        connectionState = .idle
        connectionMessage = nil
        notifyConnectionStateChanged()
    }

    private func saveAndCheckConnection() {
        connectionTask?.cancel()
        connectionTask = nil
        guard saveCurrentSettings() else { return }

        ProviderSettingsStore.setConnected(false, for: .openrouter)
        onSettingsChanged()
        connectOpenRouter()
    }

    private func saveCurrentSettings() -> Bool {
        switch ProviderSettingsStore.setApiKey(apiKey, for: .openrouter) {
        case .success:
            ProviderSettingsStore.setModelName(modelID, for: .openrouter, purpose: purpose)
            ProviderSettingsStore.setOpenRouterRoutingMode(routingMode)
            ProviderSettingsStore.setOpenRouterPreferredProviders(
                OpenRouterRequestOptions.preferredProviders(from: preferredProvidersRaw)
            )
            return true
        case .failure(let error):
            Self.logger.error(
                "Failed to save OpenRouter API key: \(error.localizedDescription, privacy: .public)"
            )
            ProviderSettingsStore.setConnected(false, for: .openrouter)
            connectionState = .failed
            connectionMessage = "API 키를 안전하게 저장하지 못했습니다. Keychain 접근을 확인한 후 다시 시도해 주세요."
            notifyConnectionStateChanged()
            onSettingsChanged()
            return false
        }
    }

    private func connectOpenRouter() {
        connectionState = .checking
        connectionMessage = "Saving settings and checking connection..."
        notifyConnectionStateChanged()

        let trimmedAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)

        connectionTask = Task {
            let checker = AIProviderConnectionChecker()

            do {
                let result = try await checker.connect(
                    provider: .openrouter,
                    apiKey: trimmedAPIKey,
                    customBaseURL: nil
                )
                guard Task.isCancelled == false else { return }

                ProviderSettingsStore.setConnected(true, for: .openrouter)
                connectionState = .connected
                connectionMessage = result.message
                notifyConnectionStateChanged()
                onSettingsChanged()
            } catch {
                guard Task.isCancelled == false else { return }

                ProviderSettingsStore.setConnected(false, for: .openrouter)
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
