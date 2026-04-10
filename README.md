# Ailot

Claude Code를 모바일(iOS)에서 제어하는 전용 SSH 클라이언트 앱.

> SSH로 연결된 원격 환경에서 실행 중인 Claude Code를 iPhone으로 쾌적하게 제어하는 네이티브 클라이언트.

## 컨셉

- **순수 SSH** — 서드파티 서버 중계 없음. 코드 한 줄도 외부로 나가지 않음
- **투명성** — 앱이 백그라운드에서 실행하는 커맨드를 사용자에게 명시적으로 공개
- **Claude Code 특화** — 범용 터미널이 아니라 Claude Code UX에 최적화
- **오픈소스** — MIT 라이선스

## 주요 기능 (계획)

- SSH 연결 및 tmux 세션 스트리밍
- 승인 프롬프트 인터셉트 (y/n, 선택지 UI)
- 커스텀 키패드 (ESC, 방향키, Ctrl+C)
- 슬래시 커맨드 팔레트
- Diff 뷰어 팝업
- 다중 세션 관리
- 네이티브 상태 표시줄 (git 브랜치, 미커밋 파일, Claude usage)
- 한국어 IME 정상 입력

## 기술 스택

- Swift 6 + SwiftUI
- NMSSH / SwiftSH (SSH)
- SwiftTerm (터미널 렌더링)
- iOS Keychain (SSH 키 저장)

## 개발 상태

Phase 1 (MVP) 진행 예정. [이슈 트래커](https://github.com/gumab/ailot/issues) 참고.
