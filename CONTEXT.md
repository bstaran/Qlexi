# ELQ

AI 기반 번역/OCR을 제공하는 macOS 메뉴바 앱의 도메인 언어.

## Language

**AI Provider**:
번역·설명·채팅을 수행하는 원격 또는 로컬 모델 백엔드(Claude, OpenAI, Gemini, Ollama).
_Avoid_: AI service, LLM backend

**Translation Session**:
메인 워크스페이스에서 이어지는 번역 대화 단위. 메시지 히스토리와 follow-up insights를 포함한다.
_Avoid_: chat thread, conversation

**Direct Translation**:
선택 텍스트·클립보드·OCR에서 진입하는 커서 근처 경량 번역 HUD 흐름.
_Avoid_: popup translate, quick translate

**Word Meaning**:
문장 맥락 안에서 단어의 뜻·활용형을 조회한 결과.
_Avoid_: dictionary lookup, vocab card
