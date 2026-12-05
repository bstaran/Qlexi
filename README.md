<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/brand/qlexi-logo-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="assets/brand/qlexi-logo-light.svg" />
    <img alt="Qlexi" src="assets/brand/qlexi-logo-light.png" width="320" />
  </picture>
</p>

<p align="center">
  <strong>Native macOS AI translation, on-device screen OCR capture, and personal vocabulary companion.</strong>
</p>

<p align="center">
  <img alt="Platform: macOS" src="https://img.shields.io/badge/platform-macOS-0D9488?style=flat-square" />
  <img alt="Swift 5.9+" src="https://img.shields.io/badge/Swift-5.9%2B-0F172A?style=flat-square" />
  <img alt="SwiftUI + AppKit" src="https://img.shields.io/badge/UI-SwiftUI%20%2B%20AppKit-0F766E?style=flat-square" />
  <img alt="License: Apache-2.0" src="https://img.shields.io/badge/license-Apache--2.0-111827?style=flat-square" />
</p>

---

## Overview

**Qlexi** (Quick + Lexicon) is a lightweight, zero-dependency native macOS menu bar application built around a focused reading and language workflow: **encounter text anywhere on screen, understand it in context, and save words to your personal vocabulary**.

Instead of breaking focus to copy text into browser tabs, Qlexi lets you translate selected text or capture any screen region with Apple Vision OCR, read instant streaming translations in a floating HUD near your cursor, hand off directly into a full follow-up conversation without re-translating, inspect contextual word meanings and verb inflections, and build a local vocabulary notebook.

## Key Features

- **Direct Translation HUD**: Translate selected text or clipboard content immediately in a compact floating HUD near the cursor, with seamless handoff to the main workspace.
- **On-Device Screen OCR Capture**: Capture any screen region using ScreenCaptureKit and Apple Vision Framework to recognize and translate text in one step, including Option-key language preset switching.
- **Multi-Provider AI Support**: Bring your own API keys or run fully local models across **Claude (Anthropic)**, **OpenAI**, **xAI (Grok)**, **OpenRouter**, **Gemini**, **Ollama**, and **Custom OpenAI-compatible endpoints**.
- **Per-Workflow Provider Routing**: Configure separate providers and models for **General Translation** and **OCR Translation** so you can balance latency, cost, and reasoning depth per workflow.
- **Contextual Word Meaning & Vocabulary**: Click any word in a translation to inspect its contextual definition and inflections, then save it to your local vocabulary list.
- **Native macOS Craft**: Built with SwiftUI, AppKit, and `actor`-based Swift Concurrency. Includes Light/Dark/System themes, customizable accent colors and typography, English/Korean localization, global hotkeys, and TTS playback.

## AI Providers & Setup

All built-in and custom providers share a unified configuration flow in **Settings > API**:

1. Choose **General Translation** or **OCR Translation** under **Usage**.
2. Select a built-in provider from **Provider** (or click **Add Custom Provider** for any OpenAI-compatible endpoint).
3. Enter your API key (optional for Ollama and local endpoints) and model identifier.
4. *(Optional)* Configure provider-specific options such as **Reasoning Effort** (OpenAI, xAI, OpenRouter, custom providers), **Routing Mode / Preferred Providers** (OpenRouter), **Thinking** (Gemini), or **Base URL** (Ollama).
5. Click **Save & Verify** to store credentials in macOS Keychain and verify live connectivity against the provider's model listing endpoint.

| Provider | Default Endpoint | Default Model | Optional Controls |
| :--- | :--- | :--- | :--- |
| **Claude** | `https://api.anthropic.com/v1` | `claude-sonnet-4-20250514` | - |
| **OpenAI** | `https://api.openai.com/v1` | `gpt-4o` | `reasoning.effort` |
| **xAI (Grok)** | `https://api.x.ai/v1` | `grok-4.7` | `reasoning_effort` |
| **OpenRouter** | `https://openrouter.ai/api/v1` | `openai/gpt-4o` | Routing mode, preferred providers, `reasoning.effort` |
| **Gemini** | `https://generativelanguage.googleapis.com/v1beta` | `gemini-2.5-flash-lite` | `thinkingConfig` (`off`, `auto`, level, or token budget) |
| **Ollama** | `http://localhost:11434` | `llama2` | Custom Base URL |
| **Custom Provider** | User-configured OpenAI-compatible root | User-configured | `reasoning.effort` |

## Security & Privacy

- **Keychain-Only Credentials**: All API keys are stored in macOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`) via `KeychainManager` and never written to `UserDefaults` or disk files.
- **On-Device OCR**: Screen region capture and text recognition run locally using ScreenCaptureKit and Apple Vision Framework. Captured images remain in memory and are not saved to disk.
- **Local Data Protection**: Translation history and vocabulary data are stored locally under `~/Library/Application Support/ELQ/` with `0700` directory and `0600` file permissions.
- **Permissions**: Qlexi enables Hardened Runtime and runs outside the App Sandbox so macOS Accessibility (`AXUIElement`) and global `CGEventTap` shortcuts can read selected text across apps. No shell commands or subprocesses are executed.

## Architecture

- **Pattern**: MVVM + Actor Services + Protocol-Oriented Design
- **Concurrency**: `@MainActor` ViewModels paired with `actor`-isolated AI transports (`AIProviderTransport`, `OpenAIService`, `ClaudeService`, `GeminiService`, `OllamaService`) and persistence services
- **Zero External Dependencies**: Pure Apple frameworks (SwiftUI, AppKit, Vision, ScreenCaptureKit, Security, Carbon)

```text
ELQ/
├── Config/
│   ├── Shared.xcconfig         # Includes optional local signing overrides
│   └── Local.xcconfig.example  # Template for your local Apple Team ID
├── ELQ/
│   ├── macOS/                  # Views, HUD, global hotkeys, screen capture, OCR, TTS
│   ├── Shared/                 # Models, ViewModels, AI providers, Keychain, storage
│   └── Assets.xcassets         # Qlexi AppIcon and template MenuBarIcon
├── ELQTests/                   # Unit tests and UI design contract tests
└── assets/brand/               # Qlexi SVG and PNG brand identity assets
```

## Building from Source

### Requirements

- Xcode with Swift 5.9+ (project currently targets `MACOSX_DEPLOYMENT_TARGET = 26.2` in `ELQ.xcodeproj`; codebase uses macOS 14+ APIs)
- **Accessibility** permission (for global shortcut text selection)
- **Screen Recording** permission (for OCR region capture)

### Local Signing Setup (Optional)

Signing credentials are never committed to the repository. To sign local builds with your own Apple Developer Team ID:

```bash
cp Config/Local.xcconfig.example Config/Local.xcconfig
# Edit Config/Local.xcconfig and replace YOUR_TEAM_ID with your Apple Team ID
```

### Build, Test, and Lint

```bash
# Clone the repository
git clone https://github.com/bstaran/Qlexi.git
cd Qlexi

# Build (Debug)
xcodebuild -project ELQ.xcodeproj -scheme ELQ -configuration Debug build -destination 'platform=macOS'

# Run tests with code coverage
xcodebuild -project ELQ.xcodeproj -scheme ELQ -destination 'platform=macOS' -enableCodeCoverage YES test

# Lint (requires SwiftLint)
swiftlint lint ELQ
```

## Roadmap

- Spaced-repetition review and active-recall quizzes for saved vocabulary words
- Additional local model presets and vocabulary export formats

## Brand Assets

Vector SVG and transparent PNG brand assets (Light and Dark variants) are located in [`assets/brand/`](assets/brand/).

## License

Licensed under the [Apache License 2.0](LICENSE).
