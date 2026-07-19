//
//  APISettingsView.swift
//  ELQ
//
//  Created by BongChun An on 2/11/26.
//

import SwiftUI

// MARK: - API Settings View

internal struct APISettingsView: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    @AppStorage("apiProvider") private var apiProviderRaw = AIProvider.claude.rawValue
    @AppStorage("enableiCloudSync") private var enableiCloudSync = false
    @State private var settingsRefreshToken = 0
    @State private var connectionState = ProviderConnectionViewState.idle
    @State private var connectionMessage: String?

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

    private var statusTitle: String {
        if connectionState.isBusy {
            return "Saving..."
        }
        if connectionState == .failed {
            return "Failed"
        }
        if isConnected || connectionState == .connected {
            return "Connected"
        }
        return "Not connected"
    }

    private var statusIcon: String {
        if connectionState.isBusy {
            return "arrow.triangle.2.circlepath"
        }
        if connectionState == .failed {
            return "exclamationmark.triangle.fill"
        }
        if isConnected || connectionState == .connected {
            return "checkmark.circle.fill"
        }
        return "exclamationmark.circle"
    }

    private var statusColor: Color {
        if connectionState.isBusy {
            return theme.statusWarning
        }
        if connectionState == .failed {
            return theme.statusError
        }
        if isConnected || connectionState == .connected {
            return theme.statusSuccess
        }
        return theme.textSecondary
    }

    private var statusBadgeBackground: Color {
        statusColor.opacity(0.14)
    }

    private var accessibilityStatusValue: String {
        if let connectionMessage, connectionState != .idle, connectionMessage.isEmpty == false {
            return "\(statusTitle). \(connectionMessage)"
        }
        return statusTitle
    }

    // MARK: - Body

    internal var body: some View {
        Form {
            Section {
                statusStrip
            }

            Section("AI Provider") {
                SettingsControlRow(
                    title: "Provider",
                    description: "Choose the AI service used for translations"
                ) {
                    Picker("", selection: $apiProviderRaw) {
                        ForEach(AIProvider.settingsSelectableProviders) { provider in
                            Text(provider.displayName).tag(provider.rawValue)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .fixedSize()
                }
            }

            Section("\(currentProvider.displayName) Configuration") {
                ProviderSettingsFields(
                    provider: currentProvider,
                    isActive: true,
                    onSettingsChanged: {
                        settingsRefreshToken += 1
                    },
                    onConnectionStateChanged: { state, message in
                        connectionState = state
                        connectionMessage = message
                    }
                )
            }

            Section("Sync") {
                SettingsControlRow(
                    title: "iCloud Settings Sync",
                    description: "Sync settings across your devices using iCloud. Coming soon."
                ) {
                    Toggle("", isOn: $enableiCloudSync)
                        .labelsHidden()
                        .toggleStyle(.switch)
                }
                // TODO: Implement actual iCloud sync logic
            }
        }
        .formStyle(.grouped)
        .animation(
            accessibilityReduceMotion ? nil : AppMotion.stateChangeAnimation,
            value: connectionState
        )
        .animation(
            accessibilityReduceMotion ? nil : AppMotion.stateChangeAnimation,
            value: apiProviderRaw
        )
        .onAppear {
            ensureSelectableProvider()
        }
        .onChange(of: apiProviderRaw) { _, _ in
            ensureSelectableProvider()
            connectionState = .idle
            connectionMessage = nil
        }
    }

    private var statusStrip: some View {
        HStack(alignment: .top, spacing: AppSpacing.medium) {
            Image(systemName: providerIcon(for: currentProvider))
                .font(.title2)
                .foregroundStyle(theme.brandPrimary)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: AppSpacing.small) {
                    Text(currentProvider.displayName)
                        .font(AppTypography.control)

                    statusBadge
                }

                if let connectionMessage,
                   connectionState != .idle,
                   connectionMessage.isEmpty == false {
                    Text(connectionMessage)
                        .font(AppTypography.supporting)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Provider Status")
        .accessibilityValue(accessibilityStatusValue)
    }

    private var statusBadge: some View {
        HStack(spacing: 5) {
            if connectionState.isBusy {
                ProgressView()
                    .controlSize(.mini)
            } else {
                Image(systemName: statusIcon)
                    .font(.caption2.weight(.semibold))
            }

            Text(statusTitle)
                .font(AppTypography.supporting.weight(.medium))
        }
        .foregroundStyle(statusColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(statusBadgeBackground, in: Capsule())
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
