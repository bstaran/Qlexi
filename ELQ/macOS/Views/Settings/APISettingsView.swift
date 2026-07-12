//
//  APISettingsView.swift
//  ELQ
//
//  Created by BongChun An on 2/11/26.
//

import SwiftUI

// MARK: - API Settings View

internal struct APISettingsView: View {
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

    internal var body: some View {
        Form {
            Section("Active Provider") {
                HStack(spacing: 12) {
                    Image(systemName: providerIcon(for: currentProvider))
                        .font(.title2)
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(currentProvider.displayName)
                            .font(AppTypography.control)

                        Label(
                            isConnected ? "Connected" : "Not connected",
                            systemImage: isConnected
                                ? "checkmark.circle.fill"
                                : "exclamationmark.circle"
                        )
                        .font(AppTypography.supporting)
                        .foregroundStyle(isConnected ? Color.green : Color.secondary)
                    }
                }
                .padding(.vertical, 2)
            }

            Section("AI Provider") {
                Picker(selection: $apiProviderRaw) {
                    ForEach(AIProvider.settingsSelectableProviders) { provider in
                        Text(provider.displayName).tag(provider.rawValue)
                    }
                } label: {
                    SettingsRowLabel(
                        title: "Provider",
                        description: "Choose the AI service used for translations"
                    )
                }
                .pickerStyle(.menu)
            }

            Section("\(currentProvider.displayName) Configuration") {
                ProviderSettingsFields(
                    provider: currentProvider,
                    isActive: true
                ) {
                    settingsRefreshToken += 1
                }
            }

            Section("Sync") {
                Toggle(isOn: $enableiCloudSync) {
                    SettingsRowLabel(
                        title: "iCloud Settings Sync",
                        description: "Sync settings across your devices using iCloud"
                    )
                }
                // TODO: Implement actual iCloud sync logic
            }
        }
        .formStyle(.grouped)
        .onAppear {
            ensureSelectableProvider()
        }
        .onChange(of: apiProviderRaw) { _, _ in
            ensureSelectableProvider()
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

// MARK: - Preview

#Preview("Dark") {
    APISettingsView()
        .frame(width: 620, height: 600)
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    APISettingsView()
        .frame(width: 620, height: 600)
        .withTheme()
        .preferredColorScheme(.light)
}
