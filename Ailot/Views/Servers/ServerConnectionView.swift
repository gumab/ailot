import SwiftUI

/// 서버 선택 후 연결 화면 — 연결 상태 표시 및 연결 시작
struct ServerConnectionView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var sshService = SSHConnectionService()

    let profile: ServerProfile

    @State private var showTmuxSessions = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()

                // 서버 정보
                VStack(spacing: 8) {
                    Image(systemName: "server.rack")
                        .font(.system(size: 56))
                        .foregroundStyle(.tint)
                    Text(profile.name)
                        .font(.title2.bold())
                    Text("\(profile.username)@\(profile.host):\(profile.port)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                // 연결 상태
                connectionStateView

                Spacer()

                // 액션 버튼들
                VStack(spacing: 12) {
                    // 연결됐을 때만 터미널 열기 버튼 표시
                    if sshService.connectionState == .connected, let client = sshService.client {
                        NavigationLink {
                            TmuxSessionListView(
                                client: client,
                                profileName: profile.name
                            )
                        } label: {
                            Label("터미널 열기", systemImage: "terminal.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                    }

                    actionButton
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .navigationTitle("연결")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") {
                        sshService.disconnect()
                        dismiss()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var connectionStateView: some View {
        switch sshService.connectionState {
        case .disconnected:
            Label("연결 안 됨", systemImage: "circle")
                .foregroundStyle(.secondary)

        case .connecting:
            VStack(spacing: 12) {
                ProgressView()
                    .scaleEffect(1.5)
                Text("연결 중...")
                    .foregroundStyle(.secondary)
            }

        case .connected:
            Label("연결됨", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .font(.headline)

        case .failed(let message):
            VStack(spacing: 8) {
                Label("연결 실패", systemImage: "xmark.circle.fill")
                    .foregroundStyle(.red)
                    .font(.headline)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
    }

    @ViewBuilder
    private var actionButton: some View {
        switch sshService.connectionState {
        case .disconnected, .failed:
            Button {
                Task { await sshService.connect(to: profile) }
            } label: {
                Label("연결", systemImage: "network")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

        case .connecting:
            Button {
                sshService.disconnect()
            } label: {
                Label("취소", systemImage: "xmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)

        case .connected:
            Button {
                sshService.disconnect()
            } label: {
                Label("연결 해제", systemImage: "network.slash")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .tint(.red)
        }
    }
}
