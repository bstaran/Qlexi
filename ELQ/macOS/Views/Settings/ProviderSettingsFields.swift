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
    internal let isActive: Bool
    internal let onSettingsChanged: () -> Void
    internal let onConnectionStateChanged: (ProviderConnectionViewState, String?) -> Void

    @State private var apiKey = ""
    @State private var modelName = ""
    @State private var customBaseURL = ""
    @State private var connectionState = ProviderConnectionViewState.idle
    @State private var connectionMessage: String?
    @State private var connectionTask: Task<Void, Never>?
    @State private var showAPIKey = false

    internal init(
        provider: AIProvider,
        isActive: Bool,
        onSettingsChanged: @escaping () -> Void = {},
        onConnectionStateChanged: @escaping (ProviderConnectionViewState, String?) -> Void = { _, _ in }
    ) {
        self.provider = provider
        self.isActive = isActive
        self.onSettingsChanged = onSettingsChanged
        self.onConnectionStateChanged = onConnectionStateChanged
    }

    internal var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            apiKeyField

            modelNameField

            if provider == .ollama {
                baseURLField
            }

            if let connectionMessage {
                connectionStatus(message: connectionMessage)
            }

            saveButton
        }
        .padding(.vertical, 4)
        .disabled(!isActive)
        .onAppear {
            loadSettings()
        }
        .onChange(of: provider) { _, _ in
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
        LabeledContent {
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
                .frame(minWidth: 260)

                Button {
                    showAPIKey.toggle()
                } label: {
                    Image(systemName: showAPIKey ? "eye.slash" : "eye")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .accessibilityLabel(showAPIKey ? "Hide API key" : "Show API key")
                .accessibilityHint("Toggles whether the API key is visible")
                .help(showAPIKey ? "Hide API key" : "Show API key")
            }
        } label: {
            SettingsRowLabel(
                title: "API Key",
                description: "Stored securely in your keychain"
            )
        }
    }

    // MARK: - Model Name Field

    private var modelNameField: some View {
        LabeledContent {
            TextField("Enter model name", text: $modelName)
                .textFieldStyle(.roundedBorder)
                .font(AppTypography.body)
                .frame(minWidth: 300)
        } label: {
            SettingsRowLabel(
                title: "Model Name",
                description: "Model identifier used for translation requests"
            )
        }
    }

    // MARK: - Base URL Field

    private var baseURLField: some View {
        LabeledContent {
            TextField("http://localhost:11434", text: $customBaseURL)
                .textFieldStyle(.roundedBorder)
                .font(AppTypography.body)
                .frame(minWidth: 300)
        } label: {
            SettingsRowLabel(
                title: "Base URL",
                description: "Address of the Ollama server"
            )
        }
    }

    // MARK: - Save Button

    private var saveButton: some View {
        HStack {
            Spacer()

            Button(connectionState.isBusy ? "Saving..." : "Save") {
                saveAndCheckConnection()
            }
            .disabled(connectionState.isBusy)
            .buttonStyle(.borderedProminent)
        }
    }

    private func connectionStatus(message: String) -> some View {
        Label {
            Text(message)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: connectionState.statusIcon)
        }
        .font(AppTypography.supporting)
        .foregroundStyle(connectionState.statusColor(theme: theme))
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityLabel("Connection status")
        .accessibilityValue(message)
    }

    // MARK: - Private Methods

    private func loadSettings() {
        connectionTask?.cancel()
        connectionTask = nil
        showAPIKey = false
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider)
        apiKey = ProviderSettingsStore.apiKey(for: provider)
        modelName = ProviderSettingsStore.modelName(for: provider) ?? ""
        customBaseURL = ProviderSettingsStore.customBaseURL(for: provider)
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
            ProviderSettingsStore.setModelName(modelName, for: provider)

            if provider == .ollama {
                ProviderSettingsStore.setCustomBaseURL(customBaseURL, for: provider)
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
