# AGENTS.md

Project instructions for coding agents working on **Qlexi** (Xcode project and scheme: `QLexi`), a native macOS menu bar app for AI translation, screen OCR capture, and personal vocabulary.

## 1. Core Principles

- Match the user's language in replies; write code, comments, and documentation in English unless requested otherwise.
- Keep changes minimal, focused, and consistent with existing patterns; avoid unrelated refactors.
- Consult `CONTEXT.md` for domain terminology before introducing new types or UI copy.

## 2. Stack & Layout

- **Stack**: Swift 5.9+, SwiftUI + AppKit, Vision Framework (on-device OCR), ScreenCaptureKit, Swift Concurrency (`actor`, `@MainActor`), zero third-party SPM dependencies.
- **Built-in AI Providers**: Claude, OpenAI, xAI (Grok), OpenRouter, Gemini, Ollama, plus Custom OpenAI-compatible endpoints.
- **Directories**:
  - `QLexi/Shared/` - Models, ViewModels, AI services, persistence, Keychain
  - `QLexi/macOS/` - macOS views, HUD, hotkeys, screen capture, OCR, TTS
  - `QLexiTests/` - Unit tests and UI design contract tests
  - `Config/` - `Shared.xcconfig` and `Local.xcconfig.example` (never commit `Local.xcconfig`)

## 3. Architecture & Concurrency

- Follow **MVVM + Actor Services + Protocol-Oriented Design**.
- Isolate service classes as `actor` (e.g., `actor OpenAIService: AIService`).
- Keep ViewModels on `@MainActor` (`ObservableObject` or `@Observable`); mutate UI state only on `@MainActor`.
- Conform domain errors to `LocalizedError` with clear, user-facing messages.
- Check and handle `Task` cancellation in streaming, network, OCR, and hotkey workflows.

## 4. Code Style

- 4-space indentation; follow `.swiftlint.yml` (120-char line limit).
- Keep files under 400 lines (800 lines maximum) and organize with `// MARK: -` sections.
- Specify explicit access control (`private`, `internal`, `public`).
- Prefer `OSLog` (`Logger`) over `print`; wrap any debug `print` in `#if DEBUG`.
- Do not use emojis in code, comments, or documentation.

## 5. Security & Privacy

- Never hardcode API keys, tokens, secrets, or personal paths.
- Store all API keys exclusively in macOS Keychain via `KeychainManager` (never fall back to `UserDefaults`).
- Never commit `.env`, `Config/Local.xcconfig`, `xcuserdata`, or `DEVELOPMENT_TEAM` in `QLexi.xcodeproj/project.pbxproj`.
- Review `QLexi/QLexi.entitlements` whenever modifying permissions, sandboxing, or networking.

## 6. Testing & Verification

- Add or update unit tests in `QLexiTests/` for every behavior change; mock network and AI provider calls (`HTTPTestURLProtocol`, stub fetchers).
- Keep UI design contract tests (e.g., `SettingsAndHUDDesignTests`, `AppLanguageTests`) updated when changing settings or brand copy.
- Include at least one regression test for high-risk bug fixes; target 80%+ coverage.

```bash
# Build
xcodebuild -project QLexi.xcodeproj -scheme QLexi -configuration Debug build -destination 'platform=macOS'

# Test
xcodebuild -project QLexi.xcodeproj -scheme QLexi -destination 'platform=macOS' -enableCodeCoverage YES test

# Lint
swiftlint lint QLexi
```

## 7. Pre-Submission Check

Before finishing a task, verify:
1. Build and affected tests pass with zero actor-isolation warnings or errors.
2. `swiftlint lint QLexi` reports no new violations.
3. No secrets, local paths, or `DEVELOPMENT_TEAM` edits are present in `git diff`.
