//
//  ProviderConnectionVerifier.swift
//  QLexi
//
//  Shared connection verification state and common rows for provider settings.
//

import Observation
import SwiftUI

// MARK: - Provider Settings Error Messages

internal enum ProviderSettingsErrorMessage {
    internal static var keychainSaveFailed: String {
        L10n.text(
            ko: "API 키를 안전하게 저장하지 못했습니다. Keychain 접근을 확인한 후 다시 시도해 주세요.",
            en: "Failed to save the API key securely. Please check Keychain access and try again."
        )
    }

    internal static var invalidBaseURL: String {
        L10n.text(
            ko: "유효하지 않은 Base URL입니다.",
            en: "Invalid Base URL."
        )
    }

    internal static var missingModelName: String {
        L10n.text(
            ko: "모델 이름을 입력해 주세요.",
            en: "Please enter a model name."
        )
    }
}

// MARK: - Provider Connection State Handler

internal typealias ProviderConnectionStateHandler =
    @MainActor @Sendable (ProviderConnectionViewState, String?) -> Void

// MARK: - Provider Connection Verifier

@MainActor
@Observable
internal final class ProviderConnectionVerifier {
    internal private(set) var state: ProviderConnectionViewState = .idle
    internal private(set) var message: String?

    private var connectionTask: Task<Void, Never>?
    private let checker: AIProviderConnectionChecker

    internal var isBusy: Bool {
        state.isBusy
    }

    internal init(checker: AIProviderConnectionChecker = AIProviderConnectionChecker()) {
        self.checker = checker
    }

    internal func cancel() {
        connectionTask?.cancel()
        connectionTask = nil
    }

    internal func reset(
        onStateChanged: (ProviderConnectionViewState, String?) -> Void
    ) {
        cancel()
        state = .idle
        message = nil
        onStateChanged(state, message)
    }

    internal func reportFailure(
        _ errorMessage: String,
        onStateChanged: (ProviderConnectionViewState, String?) -> Void
    ) {
        cancel()
        state = .failed
        message = errorMessage
        onStateChanged(state, message)
    }

    @discardableResult
    internal func verify(
        provider: AIProvider,
        apiKey: String,
        customBaseURL: URL? = nil,
        onConnectedChanged: @escaping @MainActor (Bool) -> Void,
        onStateChanged: @escaping @MainActor (ProviderConnectionViewState, String?) -> Void
    ) -> Task<Void, Never> {
        cancel()
        state = .checking
        message = L10n.text(
            ko: "설정을 저장하고 연결을 확인하는 중...",
            en: "Saving settings and checking connection..."
        )
        onStateChanged(state, message)

        let trimmedAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let checker = self.checker

        let task = Task { @MainActor [weak self] in
            guard let self else { return }

            do {
                let result = try await checker.connect(
                    provider: provider,
                    apiKey: trimmedAPIKey,
                    customBaseURL: customBaseURL
                )
                guard Task.isCancelled == false else { return }

                onConnectedChanged(true)
                self.state = .connected
                self.message = result.message
                onStateChanged(self.state, self.message)
            } catch {
                guard Task.isCancelled == false else { return }

                onConnectedChanged(false)
                self.state = .failed
                self.message = error.localizedDescription
                onStateChanged(self.state, self.message)
            }
        }
        connectionTask = task
        return task
    }
}

// MARK: - Shared Provider Settings Rows

internal struct SettingsReasoningEffortRow: View {
    @Environment(\.appLanguage) private var language
    @Binding internal var text: String
    internal let parameterName: String

    internal init(
        text: Binding<String>,
        parameterName: String = "reasoning.effort"
    ) {
        _text = text
        self.parameterName = parameterName
    }

    internal var body: some View {
        SettingsControlRow(
            title: "Reasoning Effort",
            description: language.text(
                ko: "선택 사항. 요청 본문에 \(parameterName) 값으로 전달됩니다",
                en: "Optional. Sent as \(parameterName) in the request body"
            )
        ) {
            SettingsTextField("high", text: $text)
        }
    }
}

internal struct SettingsSaveVerifyButton: View {
    @Environment(\.theme) private var theme
    @Environment(\.appLanguage) private var language
    internal let isBusy: Bool
    internal let accessibilityLabel: String
    internal let action: () -> Void

    internal var body: some View {
        Button(action: action) {
            if isBusy {
                HStack(spacing: AppSpacing.small) {
                    ProgressView()
                        .controlSize(.small)
                    Text(language.text(ko: "저장 중...", en: "Saving..."))
                }
            } else {
                Text(language.text(ko: "저장 및 확인", en: "Save & Verify"))
            }
        }
        .disabled(isBusy)
        .buttonStyle(.borderedProminent)
        .tint(theme.brandPrimary)
        .fixedSize()
        .layoutPriority(1)
        .accessibilityLabel(accessibilityLabel)
    }
}

internal struct SettingsSaveVerifyRow: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language

    internal let isBusy: Bool
    internal let accessibilityLabel: String
    internal let action: () -> Void

    internal var body: some View {
        HStack(alignment: .center, spacing: AppSpacing.medium) {
            Text(
                language.text(
                    ko: "자격 증명을 저장하고 연결을 확인합니다",
                    en: "Saves credentials and verifies connection"
                )
            )
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            SettingsSaveVerifyButton(
                isBusy: isBusy,
                accessibilityLabel: accessibilityLabel,
                action: action
            )
        }
        .padding(.vertical, AppSpacing.xSmall)
        .qlexiSettingsRowSurface()
    }
}
