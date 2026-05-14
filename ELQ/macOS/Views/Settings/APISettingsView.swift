//
//  APISettingsView.swift
//  ELQ
//
//  Created by BongChun An on 2/11/26.
//

import SwiftUI

// MARK: - API Settings View

struct APISettingsView: View {
    @Environment(\.theme) private var theme

    @AppStorage("apiProvider") private var apiProviderRaw = AIProvider.claude.rawValue
    @AppStorage("enableiCloudSync") private var enableiCloudSync = false
    @State private var settingsRefreshToken = 0

    // MARK: - Computed Properties

    private var currentProvider: AIProvider {
        let provider = AIProvider(rawValue: apiProviderRaw) ?? .claude
        guard AIProvider.settingsSelectableProviders.contains(provider) else {
            return .claude
        }
        return provider
    }

    private var isConnected: Bool {
        _ = settingsRefreshToken
        return ProviderSettingsStore.isConnected(for: currentProvider)
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            activeProviderCard
            providerSelectionSection
            providerSettingsSection
            iCloudSyncSection
        }
        .onAppear {
            ensureSelectableProvider()
        }
        .onChange(of: apiProviderRaw) { _, _ in
            ensureSelectableProvider()
        }
    }

    // MARK: - Active Provider Card

    private var activeProviderCard: some View {
        SettingsCard {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(theme.primaryColor.opacity(0.15))
                        .frame(width: 48, height: 48)
                    Image(systemName: providerIcon(for: currentProvider))
                        .font(.system(size: 20))
                        .foregroundColor(theme.primaryColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(currentProvider.displayName)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(isConnected ? theme.statusSuccess : theme.statusWarning)
                            .frame(width: 8, height: 8)
                        Text(isConnected ? "Connected" : "Not connected")
                            .font(.system(size: 12))
                            .foregroundColor(theme.textSecondary)
                    }
                }
                Spacer()
            }
        }
    }

    // MARK: - Provider Selection

    private var providerSelectionSection: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("AI Provider")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(theme.textPrimary)

                Picker("", selection: $apiProviderRaw) {
                    ForEach(AIProvider.settingsSelectableProviders) { provider in
                        Text(provider.displayName).tag(provider.rawValue)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 220, alignment: .leading)
            }
        }
    }

    // MARK: - Provider Settings Fields

    private var providerSettingsSection: some View {
        ProviderSettingsFields(
            provider: currentProvider,
            isActive: true
        ) {
            settingsRefreshToken += 1
        }
    }

    // MARK: - iCloud Sync

    private var iCloudSyncSection: some View {
        SettingsCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("iCloud Settings Sync")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Text("Sync settings across your devices using iCloud")
                        .font(.system(size: 12))
                        .foregroundColor(theme.textPlaceholder)
                }
                Spacer()
                Toggle("", isOn: $enableiCloudSync)
                    .toggleStyle(.switch)
                    .tint(theme.primaryColor)
                    .labelsHidden()
                // TODO: Implement actual iCloud sync logic
            }
        }
    }

    // MARK: - Private Methods

    private func providerIcon(for provider: AIProvider) -> String {
        [
            .claude: "brain.head.profile",
            .openai: "cpu",
            .gemini: "sparkles",
            .ollama: "server.rack"
        ][provider] ?? "gearshape"
    }

    private func ensureSelectableProvider() {
        guard let provider = AIProvider(rawValue: apiProviderRaw),
              AIProvider.settingsSelectableProviders.contains(provider) else {
            apiProviderRaw = AIProvider.claude.rawValue
            return
        }
    }
}

// MARK: - Provider Settings Fields

struct ProviderSettingsFields: View {
    @Environment(\.theme) private var theme

    let provider: AIProvider
    let isActive: Bool
    let onSettingsChanged: () -> Void

    @State private var apiKey = ""
    @State private var modelName = ""
    @State private var customBaseURL = ""
    @State private var connectionState = ProviderConnectionViewState.idle
    @State private var connectionMessage: String?
    @State private var connectionTask: Task<Void, Never>?
    @State private var showAPIKey = false

    init(provider: AIProvider, isActive: Bool, onSettingsChanged: @escaping () -> Void = {}) {
        self.provider = provider
        self.isActive = isActive
        self.onSettingsChanged = onSettingsChanged
    }

    var body: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("\(provider.displayName) Configuration")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(theme.textPrimary)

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
        }
        .onAppear {
            loadSettings()
        }
        .onChange(of: provider) { _, _ in
            loadSettings()
        }
        .onDisappear {
            connectionTask?.cancel()
        }
    }

    // MARK: - API Key Field

    private var apiKeyField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("API Key")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(theme.textSecondary)

            HStack(spacing: 8) {
                Group {
                    if showAPIKey {
                        TextField("Enter API key", text: $apiKey)
                    } else {
                        SecureField("Enter API key", text: $apiKey)
                    }
                }
                .textFieldStyle(.plain)
                .font(.system(size: 13, design: .monospaced))
                .padding(8)
                .background(theme.buttonSecondaryBackground.opacity(0.5))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(theme.borderColor, lineWidth: 1)
                )

                Button {
                    showAPIKey.toggle()
                } label: {
                    Image(systemName: showAPIKey ? "eye.slash" : "eye")
                        .font(.system(size: 14))
                        .foregroundColor(theme.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Model Name Field

    private var modelNameField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Model Name")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(theme.textSecondary)

            HStack(spacing: 8) {
                TextField("Enter model name", text: $modelName)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .padding(8)
                    .background(theme.buttonSecondaryBackground.opacity(0.5))
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(theme.borderColor, lineWidth: 1)
                    )
            }
        }
    }

    // MARK: - Base URL Field

    private var baseURLField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Base URL")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(theme.textSecondary)

            HStack(spacing: 8) {
                TextField("http://localhost:11434", text: $customBaseURL)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .padding(8)
                    .background(theme.buttonSecondaryBackground.opacity(0.5))
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(theme.borderColor, lineWidth: 1)
                    )
            }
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
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(theme.primaryColor)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(theme.primaryColor.opacity(0.1))
            .cornerRadius(6)
            .buttonStyle(.plain)
        }
    }

    private func connectionStatus(message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: connectionState.statusIcon)
                .font(.system(size: 12))
                .foregroundColor(connectionState.statusColor(theme: theme))
            Text(message)
                .font(.system(size: 12))
                .foregroundColor(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(10)
        .background(connectionState.statusColor(theme: theme).opacity(0.1))
        .cornerRadius(8)
    }

    // MARK: - Private Methods

    private func loadSettings() {
        connectionTask?.cancel()
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider)
        apiKey = ProviderSettingsStore.apiKey(for: provider)
        modelName = ProviderSettingsStore.modelName(for: provider) ?? ""
        customBaseURL = ProviderSettingsStore.customBaseURL(for: provider)
        connectionState = .idle
        connectionMessage = nil
    }

    private func saveAndCheckConnection() {
        connectionTask?.cancel()
        saveCurrentSettings()
        ProviderSettingsStore.setConnected(false, for: provider)
        onSettingsChanged()

        connectCurrentAIProvider()
    }

    private func saveCurrentSettings() {
        ProviderSettingsStore.setModelName(modelName, for: provider)
        ProviderSettingsStore.setApiKey(apiKey, for: provider)

        if provider == .ollama {
            ProviderSettingsStore.setCustomBaseURL(customBaseURL, for: provider)
        }
    }

    private func connectCurrentAIProvider() {
        connectionState = .checking
        connectionMessage = "Saving settings and checking connection..."

        let trimmedAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBaseURL = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        var baseURL: URL?

        if provider == .ollama, trimmedBaseURL.isEmpty == false {
            guard let parsedURL = URL(string: trimmedBaseURL) else {
                ProviderSettingsStore.setConnected(false, for: provider)
                connectionState = .failed
                connectionMessage = "유효하지 않은 Base URL입니다."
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
                onSettingsChanged()
            } catch {
                guard Task.isCancelled == false else { return }

                ProviderSettingsStore.setConnected(false, for: currentProvider)
                connectionState = .failed
                connectionMessage = error.localizedDescription
                onSettingsChanged()
            }
        }
    }
}

// MARK: - Provider Connection View State

private enum ProviderConnectionViewState {
    case idle
    case checking
    case connected
    case failed

    var isBusy: Bool {
        switch self {
        case .checking:
            return true
        case .idle, .connected, .failed:
            return false
        }
    }

    var statusIcon: String {
        switch self {
        case .idle, .checking:
            return "clock"
        case .connected:
            return "checkmark.circle.fill"
        case .failed:
            return "exclamationmark.triangle.fill"
        }
    }

    func statusColor(theme: AnyThemeColors) -> Color {
        switch self {
        case .idle, .checking:
            return theme.statusWarning
        case .connected:
            return theme.statusSuccess
        case .failed:
            return theme.statusError
        }
    }
}

// MARK: - Preview

#Preview("Dark") {
    ScrollView {
        APISettingsView()
            .padding(24)
    }
    .frame(width: 520, height: 600)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    ScrollView {
        APISettingsView()
            .padding(24)
    }
    .frame(width: 520, height: 600)
    .withTheme()
    .preferredColorScheme(.light)
}
