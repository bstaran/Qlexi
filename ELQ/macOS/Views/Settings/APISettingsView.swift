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

    // MARK: - Computed Properties

    private var currentProvider: AIProvider {
        AIProvider(rawValue: apiProviderRaw) ?? .claude
    }

    private var isConnected: Bool {
        let key = ProviderSettingsStore.apiKey(for: currentProvider)
        return !key.isEmpty
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            activeProviderCard
            providerSelectionSection
            providerSettingsSection
            iCloudSyncSection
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
                        Text(isConnected ? "Connected" : "Not configured")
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
                    ForEach(AIProvider.allCases) { provider in
                        Text(provider.displayName).tag(provider.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
        }
    }

    // MARK: - Provider Settings Fields

    private var providerSettingsSection: some View {
        ProviderSettingsFields(
            provider: currentProvider,
            isActive: true
        )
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
        switch provider {
        case .claude: return "brain.head.profile"
        case .openai: return "cpu"
        case .gemini: return "sparkles"
        case .ollama: return "server.rack"
        }
    }
}

// MARK: - Provider Settings Fields

struct ProviderSettingsFields: View {
    @Environment(\.theme) private var theme

    let provider: AIProvider
    let isActive: Bool

    @State private var apiKey = ""
    @State private var modelName = ""
    @State private var customBaseURL = ""
    @State private var showAPIKey = false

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
            }
        }
        .onAppear {
            loadSettings()
        }
        .onChange(of: provider) { _, _ in
            loadSettings()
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

                Button("Save") {
                    ProviderSettingsStore.setApiKey(apiKey, for: provider)
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(theme.primaryColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(theme.primaryColor.opacity(0.1))
                .cornerRadius(6)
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

                Button("Save") {
                    ProviderSettingsStore.setModelName(modelName, for: provider)
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(theme.primaryColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(theme.primaryColor.opacity(0.1))
                .cornerRadius(6)
                .buttonStyle(.plain)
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

                Button("Save") {
                    ProviderSettingsStore.setCustomBaseURL(customBaseURL, for: provider)
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(theme.primaryColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(theme.primaryColor.opacity(0.1))
                .cornerRadius(6)
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Private Methods

    private func loadSettings() {
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider)
        apiKey = ProviderSettingsStore.apiKey(for: provider)
        modelName = ProviderSettingsStore.modelName(for: provider) ?? ""
        customBaseURL = ProviderSettingsStore.customBaseURL(for: provider)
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
