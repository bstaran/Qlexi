<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/brand/qlexi-logo-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="assets/brand/qlexi-logo-light.svg" />
    <img alt="Qlexi" src="assets/brand/qlexi-logo-light.png" width="320" />
  </picture>
</p>

<p align="center">
  <strong>Native macOS AI translation, screen OCR capture, and personal vocabulary companion.</strong>
</p>

<p align="center">
  <img alt="Platform: macOS" src="https://img.shields.io/badge/platform-macOS-0D9488?style=flat-square" />
  <img alt="Swift 5.9+" src="https://img.shields.io/badge/Swift-5.9%2B-0F172A?style=flat-square" />
  <img alt="SwiftUI" src="https://img.shields.io/badge/UI-SwiftUI%20%2B%20AppKit-0F766E?style=flat-square" />
</p>

---

## Overview

**Qlexi** (Quick + Lexicon) is a lightweight, native macOS menu bar application designed around a simple language workflow: **encounter text anywhere on screen, understand it in context, and keep words in your personal vocabulary**.

Instead of breaking focus to switch browser tabs, Qlexi lets you select text or capture any screen region via Apple Vision OCR, inspect instant contextual translations in a compact floating HUD near your cursor, look up word meanings and inflections in context, and build a personal vocabulary list for future study.

## Key Features

- **Direct Translation HUD**: Translate selected text or clipboard content immediately in a floating HUD near the cursor, with seamless handoff to the main workspace without re-translating.
- **Screen OCR Capture**: Capture any region of your screen using Apple Vision Framework to recognize text and translate it in one step, with Option-key language preset switching.
- **Contextual Word Meaning & Vocabulary**: Click words inside translations to inspect contextual definitions and verb inflections, then save words into your local vocabulary notebook.
- **Multi-Provider AI Support**: Bring your own API keys or run fully local models across **Claude (Anthropic)**, **OpenAI**, **Gemini**, **OpenRouter**, **Ollama**, and **Custom OpenAI-compatible endpoints**.
- **Native macOS Experience**: Built with SwiftUI, AppKit, and Actor-based Swift concurrency. Supports Light/Dark/System themes, customizable accent colors and typography, Korean/English UI localization, global hotkeys, and Keychain-secured credentials.

## Architecture

- **Pattern**: MVVM + Actor Services + Protocol-Oriented Design
- **Concurrency**: `@MainActor` ViewModels paired with `actor`-isolated AI providers and persistence services
- **Security**: API keys are stored strictly in macOS Keychain via `KeychainManager`

```text
ELQ/
├── ELQ/
│   ├── macOS/          # macOS views, HUD, hotkeys, screen capture, OCR, TTS
│   ├── Shared/         # Models, ViewModels, AI provider services, Keychain
│   └── Assets.xcassets # Qlexi AppIcon and template MenuBarIcon
├── ELQTests/           # Unit and UI design contract tests
└── assets/brand/       # Qlexi SVG and PNG brand identity assets
```

## Getting Started

### Requirements

- macOS 14.0+ (built with Xcode 16+ / Swift 5.9+)
- Accessibility permission (for global shortcut text selection)
- Screen Recording permission (for OCR region capture)

### Build and Test

```bash
# Clone the repository
git clone https://github.com/bstaran/Qlexi.git
cd Qlexi

# Build (Debug)
xcodebuild -project ELQ.xcodeproj -scheme ELQ -configuration Debug build -destination 'platform=macOS'

# Run tests with code coverage
xcodebuild -project ELQ.xcodeproj -scheme ELQ -destination 'platform=macOS' -enableCodeCoverage YES test
```

## Roadmap

- Spaced-repetition review and active-recall quizzes for saved vocabulary words
- Additional local model presets and export formats

## Brand Assets

Vector SVG and transparent PNG brand assets (Light and Dark variants) are located in [`assets/brand/`](assets/brand/).
