# Ailot 프로젝트 가이드

> Claude Code를 모바일(iOS)에서 제어하는 전용 SSH 클라이언트 앱.
> 기획안: Notion — "Ailot — AI 코딩 에이전트 모바일 제어 앱 기획안"

## 매 태스크 필수 체크리스트
> 모든 태스크(#XX) 시작/진행/완료 시 반드시 따를 것. 이 체크리스트를 건너뛰지 마라.

1. **시작 전**: `gh issue view XX`로 이슈 확인 (없으면 먼저 생성) → 사용자에게 작업 방향 브리핑 → 확인 받은 뒤 이슈 브랜치 생성(`feat/XX-설명`) → 작업 시작
2. **작업 중**: 발견한 중요 사항, 결정 사유, 예상 밖 변경 → **즉시** 이슈에 기록 (체크리스트 상태, 새로 발견한 사실, 제외/변경 사항, 관련 이슈 링크 등)
3. **커밋 전**: 빌드 테스트 통과 확인, `.claude/settings.json` 변경 있으면 함께 포함
4. **PR 생성 시**: `closes #XX` 또는 `refs #XX` 연결, `--assignee gumab`
5. **완료 시**: 이슈 체크리스트 갱신, 작업 결과 코멘트

## 역할 정의
- **gumab**: 이슈 생성자 · PR reviewer · 최종 머지 담당
- **Claude (ailot-claude-bot[bot])**: 이슈 해결 작업자 · 코드 작성 · PR 생성
- **GitHub 계정 사용 기준**:
  - **gumab 계정** (기본 인증): 이슈 생성(`gh issue create`), 이슈 편집(`gh issue edit`) — 사용자의 요구사항/의사결정
  - **봇 계정** (`scripts/bot-gh.sh`): git commit, git push, `gh pr create`, 이슈 코멘트(`scripts/bot-gh.sh issue comment`) — Claude의 작업 내역/답변

## 맥락 데이터 저장 원칙
> 여러 컴퓨터에서 작업하므로, 맥락은 반드시 **git 저장소**(CLAUDE.md) 또는 **GitHub Issues**에 저장해야 함.

- **프로젝트 규칙/가이드** → CLAUDE.md 파일들 (소스코드에 커밋, 모든 머신에서 접근 가능)
- **태스크별 맥락/조사 결과** → GitHub Issues (본문 + 코멘트)
- **로컬 memory 시스템** (`~/.claude/`) → 해당 머신에서만 유효한 보조 캐시. 중요 정보는 여기에만 두지 마라
- CLAUDE.md에 넣기 애매한 프로젝트 맥락 → GitHub Issue에 기록 후 CLAUDE.md에서 이슈 번호로 참조
- **규칙 추가/변경 시**: 이 CLAUDE.md 구조(루트=프로세스, 하위=도메인)에서 가장 적절한 위치에 배치
- **규칙 변경 시 settings.json 연동 점검**: 역할/계정/권한 관련 규칙이 바뀌면 `.claude/settings.json`의 허용 목록·훅 설정도 함께 맞춰야 하는지 확인

## 이슈 맥락 보존
> 세션은 유한하고, 다음 세션의 Claude는 이슈만 보고 작업한다. **이슈가 곧 작업 명세서다.**

- **조사/분석 결과는 원본 이슈에 상세하게 기록** — 요약만 남기지 마라. 코드, 발견한 데이터, 판단 근거를 그대로 남겨라
- **새 이슈 생성 시**: 조사 이슈 링크 + 해당 이슈에서 발견한 핵심 내용 인용. "다음 세션에서 이 이슈만 보고도 작업 가능한가?" 자문
- **이슈 본문 수정** (`gh issue edit XX --body`): 스펙 변경, 작업 범위 변경 등 이슈의 정의 자체가 바뀌는 경우
- **이슈 코멘트** (`scripts/bot-gh.sh issue comment XX --body`): 작업 진행 경과, 발견한 문제, 결정 사유, PR 링크 (봇 계정)

## GitHub 봇 계정 (자동 설정)
- Claude의 git commit/push/PR은 **`ailot-claude-bot[bot]`** 계정으로 실행
- **SessionStart 훅이 자동으로 설정** — 수동 토큰 활성화 불필요
- **사용법**:
  - `git commit`, `git push` → 자동 (env var로 봇 identity)
  - `gh pr create` → `scripts/bot-gh.sh pr create ...`
  - `gh issue create/edit/comment` → GH_TOKEN 미설정 → **gumab 계정으로 실행**
- 토큰 만료 시 → `bash scripts/setup-claude-session.sh` 재실행
- GitHub App 설정: `docs/bot-setup.md`
- **봇 App ID/Installation ID**: `scripts/project-config.sh`에서 설정 (GitHub App 생성 후 업데이트 필요)

## 작업 트래커 (GitHub Issues)
- **Repo**: `gumab/ailot`
- 이슈 확인: `gh issue view XX` 또는 `gh issue list`
- **라벨 정의**:
  - 영역: `ios`(iOS 앱), `arch`(아키텍처/설계), `ssh`(SSH 연동), `ux`(UI/UX)
  - 유형: `bug`(버그), `epic`(에픽), `on-hold`(보류), `reopened`(재오픈)
  - 워크플로우: `quick-win`, `blocked`
- **이슈 통합 원칙**: 관련된 기능은 하나의 이슈로 관리. 통합 시 기존 이슈를 `not_planned`로 close

## GitHub Projects 상태 워크플로우
- **Backlog** → **Todo** → **In Progress** → **In Review** → **Done**
- **Cancelled**: `gh issue close XX --reason "not planned"`
- 보류/재오픈은 라벨(`on-hold`, `reopened`)로 관리

## 커밋 컨벤션
- **형식**: `type:#XX 작업 내용 요약`
- **type**: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `chore`
- 예시: `feat:#2 SSH 연결 관리 구현`, `fix:#5 tmux 세션 재연결 버그 수정`

## 작업 진행 규칙
- 각 태스크(#XX) 작업 시작 전 `gh issue view XX`로 이슈 확인
- 사용자에게 작업 방향 브리핑 후 확인 받은 뒤 시작
- **사용자 메시지에 #XX가 언급되면**: 해당 세션에서 아직 안 읽은 이슈라면 먼저 확인
- **응답 마치기 전 자문**: "이 작업의 맥락이 이슈에 충분히 남았나?"
- **커밋 전 빌드 확인**: Swift 코드 변경 시 빌드 확인 필수

## 커밋 습관
- **브리핑 → 컨펌 → 자율 커밋** 흐름이 기본
- **조사/추적 요청과 작업 지시를 구분할 것** — "확인해봐"는 코드 변경 지시가 아님
- **자율 커밋 모드**(브리핑 컨펌 후)에서는 커밋만 자율. push/PR은 묶어서 확인
- **커밋 시 `.claude/settings.json` 변경사항이 있으면 항상 함께 포함**

---

## 프로젝트 기술 스택
- **언어**: Swift 6
- **UI**: SwiftUI + UIKit
- **SSH**: NMSSH 또는 SwiftSH (검토 중)
- **터미널 렌더링**: SwiftTerm
- **보안 저장**: iOS Keychain
- **로컬 저장**: SwiftData
- **패키지 매니저**: Swift Package Manager

## 아키텍처 방향
> 두 방향 검토 중 (Notion 기획안 참고)

- **Plan A — 터미널 파싱**: SSH stdout 스트림을 앱이 직접 읽어 Claude Code 프롬프트 패턴 감지. 서버 설치 불필요.
- **Plan B — ailot-agent**: 서버에 경량 에이전트 설치. PreToolUse 훅 + WebSocket. 2026-04-10 테스트에서 작동 확인.

최종 방향은 아키텍처 이슈에서 논의 후 결정.

## 빌드
```bash
# Xcode 빌드 (시뮬레이터)
xcodebuild -scheme Ailot -destination 'platform=iOS Simulator,name=iPhone 16' build
```
