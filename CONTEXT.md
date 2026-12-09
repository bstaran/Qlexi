# QLexi

AI 기반 번역/OCR을 제공하는 macOS 메뉴바 앱의 도메인 언어.

## Language

**AI Provider**:
번역·설명·채팅을 수행하는 원격 또는 로컬 모델 백엔드(Claude, OpenAI, Gemini, Ollama).
_Avoid_: AI service, LLM backend

**Translation Session**:
메인 워크스페이스에서 이어지는 번역 대화 단위. 메시지 히스토리와 follow-up insights를 포함한다.
_Avoid_: chat thread, conversation

**Direct Translation**:
선택 텍스트, 클립보드, OCR에서 진입하는 커서 근처 경량 번역 플로팅 창(Floating Window) 흐름.
_Avoid_: popup translate, quick translate

**Direct Translation Handoff**:
완료된 Direct Translation을 추가 번역 없이 Main Window Shell의 Translation Session으로 이어가는 흐름.
_Avoid_: retranslate in main window, expand-and-retry

**Word Meaning**:
문장 맥락 안에서 단어의 뜻·활용형을 조회한 결과.
_Avoid_: dictionary lookup, vocab card

**OCR Capture**:
화면 영역을 찍어 글자를 읽고 Direct Translation으로 넘기는 흐름.
_Avoid_: screen scrape, vision job

**Translation Preferences**:
번역 언어 쌍, 스트리밍 on/off, Direct 주/보조 언어, 선택 AI Provider 같은 사용자 번역 설정.
_Avoid_: app settings blob, UserDefaults keys

**Main Window Shell**:
사이드바와 content slot만 소유하는 메인 창 골격. Translation Session / Settings workspace를 slot에 끼운다.
_Avoid_: MainPopover chrome bag, omnibus root view

**Main Window Coordinator**:
메인 창의 selectedTab, sidebar presentation, translate-entry mailbox를 소유하는 navigation seam.
_Avoid_: pending-action mailbox-only coordinator

**Settings Workspace**:
메인 창 content slot 안의 설정 화면(General / Shortcuts / API). 별도 Settings scene이 아니다.
_Avoid_: settings mini-app, dedicated settings window
