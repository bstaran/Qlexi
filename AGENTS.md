# AGENTS.md

이 문서는 ELQ 저장소에서 작업하는 코딩 에이전트를 위한 프로젝트 전용 실행 가이드입니다.

## 1) 기본 원칙

- 사용자 응답, 설명, 커밋 메시지는 한국어로 작성합니다.
- 변경은 최소 단위로 수행하고, 근거 없는 대규모 리팩터링은 피합니다.
- 기존 패턴(아키텍처/네이밍/스타일)을 우선 보존합니다.
- 민감 정보(API 키, 토큰, 시크릿)는 절대 하드코딩하지 않습니다.

## 2) 프로젝트 개요

- 앱 성격: AI 기반 번역/OCR을 제공하는 macOS 메뉴바 앱
- 핵심 스택:
  - Swift 5.9+
  - SwiftUI (macOS 14+)
  - Vision Framework (OCR)
  - Actor 기반 동시성
- AI Provider: Claude, OpenAI, OpenRouter, Gemini, Ollama

## 3) 아키텍처 규칙 (필수)

- 패턴: MVVM + Actor + Protocol-Oriented Design
- Service 계층은 `actor`로 구현합니다.
- ViewModel 계층은 `@MainActor` + `ObservableObject`를 유지합니다.
- 에러 타입은 가능한 `LocalizedError`를 구현해 사용자 친화 메시지를 제공합니다.
- UI 상태 변경은 메인 액터에서만 수행합니다.
- 장시간 작업은 `Task` 취소를 고려해 구현합니다.

예시:

```swift
@MainActor
final class ChatViewModel: ObservableObject { }

actor AIProviderService: AIService { }
```

## 4) 코드 스타일

- 들여쓰기: 4 spaces
- 줄 길이: 120자 권장 (`.swiftlint.yml` 기준)
- 파일 길이: 400줄 권장, 800줄 초과 금지
- 접근 제어자(`private/internal/public`)는 명시적으로 작성합니다.
- 파일 구조는 `// MARK: -` 섹션으로 구분합니다.
- `print` 사용 시 `#if DEBUG`로 감싸고, 가능하면 `OSLog`를 우선 사용합니다.
- 코드/주석/문서에 이모지를 사용하지 않습니다.

## 5) 디렉토리 가이드

- 앱 소스: `ELQ/`
- macOS 전용 UI/서비스: `ELQ/macOS/`
- 공유 모델/뷰모델/서비스: `ELQ/Shared/`
- 테스트: `ELQTests/`
- 도구 규칙:
  - 린트 설정: `.swiftlint.yml`
  - Claude 관련 운영 리소스: `.claude/`
  - Codex 스킬: `.codex/skills/`

## 6) 보안 규칙

- API 키/토큰은 하드코딩 금지
- 민감 데이터는 `KeychainManager` 사용
- `.env` 및 로컬 설정은 커밋하지 않음
- 샌드박스/네트워크 권한 변경 시 `entitlements` 영향도를 함께 검토

## 7) 테스트 규칙

- 기능 변경 시 관련 테스트(`ELQTests`)를 함께 추가/수정합니다.
- 외부 의존성(네트워크/AI Provider)은 Mock으로 대체합니다.
- 회귀 위험이 큰 수정은 최소 1개 이상 재현 테스트를 포함합니다.
- 목표 커버리지는 80% 이상을 유지합니다.

## 8) 권장 명령어

```bash
# Build
xcodebuild -project ELQ.xcodeproj -scheme ELQ -configuration Debug build -destination 'platform=macOS'

# Test
xcodebuild -project ELQ.xcodeproj -scheme ELQ -destination 'platform=macOS' -enableCodeCoverage YES test

# Lint
swiftlint lint ELQ
```

필요 시 `.claude/commands/*.md`의 워크플로우(빌드/테스트/린트/커밋)를 참고합니다.

## 9) 작업 체크리스트

변경 제출 전 아래를 확인합니다.

1. 빌드가 성공하는가?
2. 변경 영향 테스트가 통과하는가?
3. Actor isolation / `@MainActor` 위반이 없는가?
4. 하드코딩된 민감 정보가 없는가?
5. 로그/에러 메시지가 사용자 친화적인가?
6. 불필요한 파일 변경(포맷 노이즈, 생성물)이 없는가?

## 10) 병렬 작업 원칙

- 독립 가능한 작업(예: 문서 수정 + 테스트 보강)은 병렬로 진행할 수 있습니다.
- 단, 동일 파일 동시 수정은 피하고 파일 소유권을 분리합니다.
- 병렬 작업 후에는 반드시 최종 통합 검증(빌드/테스트)을 1회 수행합니다.
