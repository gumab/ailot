import SwiftUI
import Citadel

/// SSH 연결 후 tmux 세션 목록 표시 + 연결/신규 생성
struct TmuxSessionListView: View {
    let client: SSHClient
    let profileName: String

    @State private var sessions: [TmuxSessionInfo] = []
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var activeSession: TmuxTerminalSession?
    @State private var showTerminal = false

    var body: some View {
        Group {
            if isLoading {
                loadingView
            } else if let error = loadError {
                errorView(error)
            } else {
                sessionList
            }
        }
        .navigationTitle(profileName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await loadSessions() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(isLoading)
            }
        }
        .task {
            await loadSessions()
        }
        .fullScreenCover(isPresented: $showTerminal) {
            if let session = activeSession {
                TmuxTerminalView(session: session)
            }
        }
    }

    // MARK: - Subviews

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("tmux 세션 조회 중...")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorView(_ message: String) -> some View {
        ContentUnavailableView {
            Label("조회 실패", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("재시도") {
                Task { await loadSessions() }
            }
        }
    }

    private var sessionList: some View {
        List {
            // 새 세션 생성
            Section {
                Button {
                    let name = TmuxService.newSessionName(existing: sessions)
                    openSession(command: TmuxService.attachCommand(sessionName: name))
                } label: {
                    Label("새 tmux 세션 시작", systemImage: "plus.circle.fill")
                        .foregroundStyle(.tint)
                }
            }

            // 기존 세션 목록
            if !sessions.isEmpty {
                Section("기존 세션") {
                    ForEach(sessions) { session in
                        Button {
                            openSession(command: TmuxService.attachCommand(sessionName: session.name))
                        } label: {
                            SessionRowView(session: session)
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                Section {
                    Text("실행 중인 tmux 세션이 없습니다")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                }
            }
        }
    }

    // MARK: - Actions

    private func loadSessions() async {
        isLoading = true
        loadError = nil
        do {
            sessions = try await TmuxService.listSessions(client: client)
        } catch {
            loadError = error.localizedDescription
        }
        isLoading = false
    }

    private func openSession(command: String) {
        let session = TmuxTerminalSession()
        session.start(client: client, command: command)
        activeSession = session
        showTerminal = true
    }
}

struct SessionRowView: View {
    let session: TmuxSessionInfo

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(session.name)
                    .font(.headline)
                Text("\(session.windows)개 창")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if session.isAttached {
                Label("연결됨", systemImage: "circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
                    .labelStyle(.iconOnly)
            }
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}
