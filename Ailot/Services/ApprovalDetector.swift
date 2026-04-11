import Foundation

/// Claude Code 승인 프롬프트 감지 서비스
/// stdout 스트림에서 ❯ 선택 패턴을 탐지해 DetectedPrompt 발행
@MainActor
final class ApprovalDetector: ObservableObject {
    @Published var currentPrompt: DetectedPrompt?

    private var lastCheckedByteCount = 0

    // MARK: - Model

    struct DetectedPrompt: Equatable {
        let title: String
        let detail: String
        let choices: [Choice]

        struct Choice: Identifiable, Equatable {
            let id: UUID
            let label: String
            let sendText: String   // tmux로 전송할 텍스트 (개행 제외)

            init(label: String, sendText: String) {
                self.id = UUID()
                self.label = label
                self.sendText = sendText
            }

            static func == (lhs: Choice, rhs: Choice) -> Bool {
                lhs.label == rhs.label && lhs.sendText == rhs.sendText
            }
        }
    }

    // MARK: - Public API

    /// 새 출력 데이터가 있을 때 호출
    func update(outputBuffer: Data) {
        guard outputBuffer.count > lastCheckedByteCount else { return }
        lastCheckedByteCount = outputBuffer.count

        let tail = outputBuffer.suffix(4000)
        let stripped = ANSIStripper.strip(tail)
        let lines = stripped
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        guard let prompt = Self.detect(in: lines) else { return }
        if currentPrompt != prompt {
            currentPrompt = prompt
        }
    }

    /// 오버레이 닫기 (선택 후 또는 취소)
    func dismiss() {
        currentPrompt = nil
        // 다음 업데이트에서 동일 위치 재감지 방지: lastChecked 유지
    }

    // MARK: - Detection

    private static func detect(in lines: [String]) -> DetectedPrompt? {
        // ❯ 가 있는 마지막 줄 찾기 — Claude Code 인터랙티브 선택 UI 신호
        guard let choiceIdx = lines.lastIndex(where: { $0.contains("❯") }) else {
            return nil
        }

        let choices = parseChoices(from: lines, choiceIdx: choiceIdx)
        guard !choices.isEmpty else { return nil }

        let contextLines = Array(lines[..<choiceIdx].suffix(8))
        let (title, detail) = extractContext(from: contextLines)

        return DetectedPrompt(title: title, detail: detail, choices: choices)
    }

    /// ❯ 가 있는 줄 및 인접 줄에서 선택지 파싱
    private static func parseChoices(from lines: [String], choiceIdx: Int) -> [DetectedPrompt.Choice] {
        // Case 1: 단일 줄에 여러 선택지 — "❯ Yes  No  Always allow"
        let choiceLine = lines[choiceIdx]
        let cleaned = choiceLine.replacingOccurrences(of: "❯", with: "").trimmingCharacters(in: .whitespaces)

        var candidates: [String] = []

        // 2개 이상의 공백으로 구분된 옵션 탐지
        let parts = cleaned.components(separatedBy: "  ")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        if parts.count > 1 {
            candidates = parts
        } else {
            // Case 2: 멀티라인 — ❯ Yes / No / Always 각 줄
            if !cleaned.isEmpty { candidates.append(cleaned) }
            for i in (choiceIdx + 1)..<min(choiceIdx + 6, lines.count) {
                let line = lines[i]
                    .replacingOccurrences(of: "❯", with: "")
                    .trimmingCharacters(in: .whitespaces)
                if line.isEmpty || line.hasPrefix("─") || line.hasPrefix("╯") { break }
                candidates.append(line)
            }
        }

        return candidates.compactMap { makeChoice(label: $0) }
    }

    private static func makeChoice(label: String) -> DetectedPrompt.Choice? {
        guard !label.isEmpty, label.count < 40 else { return nil }
        let lower = label.lowercased()

        if lower == "y" || lower.hasPrefix("yes") {
            return .init(label: "승인", sendText: "y")
        } else if lower == "n" || lower.hasPrefix("no") {
            return .init(label: "거부", sendText: "n")
        } else if lower.contains("always") {
            return .init(label: "항상 허용", sendText: "a")
        } else if lower.contains("never") || lower.contains("deny") {
            return .init(label: "거부", sendText: "n")
        } else {
            // 그 외 옵션은 첫 글자로 전송
            return .init(label: label, sendText: String(lower.prefix(1)))
        }
    }

    /// 선택지 위 줄들에서 제목 + 세부 내용 추출
    private static func extractContext(from lines: [String]) -> (title: String, detail: String) {
        // 박스 문자 제거용
        let stripBox: (String) -> String = { line in
            line
                .replacingOccurrences(of: "╭", with: "")
                .replacingOccurrences(of: "╰", with: "")
                .replacingOccurrences(of: "│", with: "")
                .replacingOccurrences(of: "─", with: "")
                .replacingOccurrences(of: "╮", with: "")
                .replacingOccurrences(of: "╯", with: "")
                .trimmingCharacters(in: .whitespaces)
        }

        var title = "확인 요청"
        var detail = ""

        for line in lines.reversed() {
            let l = stripBox(line)
            guard !l.isEmpty else { continue }

            if l.localizedCaseInsensitiveContains("allow bash") ||
               l.localizedCaseInsensitiveContains("bash") && l.localizedCaseInsensitiveContains("run") {
                title = "Bash 실행 요청"
                if detail.isEmpty { detail = l }
            } else if l.localizedCaseInsensitiveContains("do you want") ||
                      l.localizedCaseInsensitiveContains("would you like") ||
                      l.hasSuffix("?") {
                title = l.count < 60 ? l : String(l.prefix(60)) + "…"
            } else if l.localizedCaseInsensitiveContains("allow") {
                title = "실행 요청"
                if detail.isEmpty { detail = l }
            } else if detail.isEmpty {
                detail = l
            }
        }

        return (title, detail)
    }
}
