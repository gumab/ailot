import Foundation
@preconcurrency import Citadel
import NIO
import NIOSSH

// MARK: - TmuxSessionInfo

struct TmuxSessionInfo: Identifiable, Equatable {
    let name: String
    let windows: Int
    let isAttached: Bool
    var id: String { name }
}

// MARK: - TmuxTerminalSession

/// 활성 tmux PTY 세션 — AsyncStream으로 stdin/stdout 중계
@MainActor
final class TmuxTerminalSession: ObservableObject {

    @Published private(set) var outputBuffer = Data()
    @Published private(set) var isActive = false

    /// 사용자 입력을 PTY stdin으로 전달하는 스트림
    /// SwiftTermView의 Coordinator에서도 접근 가능하도록 internal
    var inputContinuation: AsyncStream<Data>.Continuation?
    private var sessionTask: Task<Void, Never>?

    // MARK: - 시작 / 종료

    func start(client: SSHClient, command: String) {
        guard !isActive else { return }
        isActive = true

        let (inputStream, inputCont) = AsyncStream<Data>.makeStream()
        inputContinuation = inputCont

        let ptyRequest = SSHChannelRequestEvent.PseudoTerminalRequest(
            wantReply: true,
            term: "xterm-256color",
            terminalCharacterWidth: 220,
            terminalRowHeight: 50,
            terminalPixelWidth: 0,
            terminalPixelHeight: 0,
            terminalModes: SSHTerminalModes([.ECHO: 1])
        )

        sessionTask = Task { [weak self] in
            do {
                try await client.withPTY(ptyRequest) { @Sendable inbound, outbound in
                    // stdin 포워딩: AsyncStream → PTY outbound (동시 실행)
                    async let inputForwarding: Void = {
                        try await outbound.write(ByteBuffer(string: command + "\n"))
                        for await data in inputStream {
                            try await outbound.write(ByteBuffer(data: data))
                        }
                    }()

                    // stdout 수신: PTY inbound → outputBuffer
                    for try await chunk in inbound {
                        if case .stdout(var buf) = chunk,
                           let bytes = buf.readBytes(length: buf.readableBytes) {
                            let data = Data(bytes)
                            await MainActor.run { self?.outputBuffer.append(data) }
                        }
                    }

                    // 스트림 종료 시 inputForwarding도 완료
                    _ = try await inputForwarding
                }
            } catch {
                // 세션 종료 (정상 exit 또는 에러)
            }

            await MainActor.run { [weak self] in
                self?.isActive = false
                self?.inputContinuation?.finish()
                self?.inputContinuation = nil
                self?.sessionTask = nil
            }
        }
    }

    func stop() {
        inputContinuation?.finish()
        sessionTask?.cancel()
        inputContinuation = nil
        sessionTask = nil
        isActive = false
    }

    // MARK: - 입력 전송

    func send(_ text: String) {
        inputContinuation?.yield(Data(text.utf8))
    }

    func sendLine(_ text: String) {
        inputContinuation?.yield(Data((text + "\n").utf8))
    }

    func sendKey(_ key: SpecialKey) {
        inputContinuation?.yield(Data(key.bytes))
    }

    func resize(cols: Int, rows: Int) async throws {
        // resize는 TTYStdinWriter.changeSize()가 필요 — 현재는 미지원
        // Phase 2에서 별도 채널 관리로 추가 예정
    }

    // MARK: - Special Keys

    enum SpecialKey {
        case escape, ctrlC, ctrlD, ctrlZ, arrowUp, arrowDown, arrowLeft, arrowRight, enter, tab

        var bytes: [UInt8] {
            switch self {
            case .escape:     return [0x1B]
            case .ctrlC:      return [0x03]
            case .ctrlD:      return [0x04]
            case .ctrlZ:      return [0x1A]
            case .arrowUp:    return [0x1B, 0x5B, 0x41]
            case .arrowDown:  return [0x1B, 0x5B, 0x42]
            case .arrowRight: return [0x1B, 0x5B, 0x43]
            case .arrowLeft:  return [0x1B, 0x5B, 0x44]
            case .enter:      return [0x0D]
            case .tab:        return [0x09]
            }
        }
    }
}

// MARK: - TmuxService

enum TmuxService {

    static func listSessions(client: SSHClient) async throws -> [TmuxSessionInfo] {
        let output: ByteBuffer
        do {
            output = try await client.executeCommand(
                "tmux list-sessions -F '#{session_name}:#{session_windows}:#{session_attached}' 2>/dev/null || true"
            )
        } catch {
            return []
        }

        guard let text = output.getString(at: 0, length: output.readableBytes),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return []
        }

        return text
            .components(separatedBy: "\n")
            .compactMap { line -> TmuxSessionInfo? in
                let parts = line.trimmingCharacters(in: .whitespacesAndNewlines)
                    .components(separatedBy: ":")
                guard parts.count == 3 else { return nil }
                return TmuxSessionInfo(
                    name: parts[0],
                    windows: Int(parts[1]) ?? 0,
                    isAttached: parts[2] == "1"
                )
            }
    }

    /// tmux attach -A: 세션 있으면 attach, 없으면 새로 생성
    static func attachCommand(sessionName: String) -> String {
        "tmux new-session -A -s \(sessionName)"
    }

    static func newSessionName(existing: [TmuxSessionInfo]) -> String {
        let base = "ailot"
        if !existing.contains(where: { $0.name == base }) { return base }
        for i in 2...99 {
            let name = "\(base)-\(i)"
            if !existing.contains(where: { $0.name == name }) { return name }
        }
        return "\(base)-\(UUID().uuidString.prefix(4))"
    }
}
