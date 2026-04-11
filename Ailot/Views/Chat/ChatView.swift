import SwiftUI

/// Claude Code 채팅 화면 — tmux 스트리밍 출력 + 입력
struct ChatView: View {
    @ObservedObject var session: TmuxTerminalSession
    @Environment(\.dismiss) private var dismiss

    @State private var inputText = ""
    @State private var isAtBottom = true
    @FocusState private var inputFocused: Bool

    private var outputText: String {
        ANSIStripper.strip(session.outputBuffer)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                outputArea
                keyToolbar
                inputBar
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)
            .navigationTitle("Claude Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
        }
        .preferredColorScheme(.dark)
        .onAppear { inputFocused = true }
    }

    // MARK: - 출력 영역

    private var outputArea: some View {
        ScrollViewReader { proxy in
            ScrollView {
                Text(outputText)
                    .font(.system(.footnote, design: .monospaced))
                    .foregroundStyle(.green)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .textSelection(.enabled)

                // 자동 스크롤 앵커
                Color.clear.frame(height: 1).id("bottom")
            }
            .background(Color.black)
            .simultaneousGesture(
                DragGesture().onChanged { _ in isAtBottom = false }
            )
            .onChange(of: session.outputBuffer) { _, _ in
                if isAtBottom {
                    withAnimation(.none) {
                        proxy.scrollTo("bottom", anchor: .bottom)
                    }
                }
            }
            // 연결 직후 바닥으로
            .onAppear {
                proxy.scrollTo("bottom", anchor: .bottom)
            }
        }
    }

    // MARK: - 특수키 툴바

    private var keyToolbar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                KeyButton("ESC")    { session.sendKey(.escape) }
                KeyButton("Tab ⇥") { session.sendKey(.tab) }
                KeyButton("↑")     { session.sendKey(.arrowUp) }
                KeyButton("↓")     { session.sendKey(.arrowDown) }
                KeyButton("←")     { session.sendKey(.arrowLeft) }
                KeyButton("→")     { session.sendKey(.arrowRight) }
                KeyButton("^C")    { session.sendKey(.ctrlC) }
                KeyButton("^D")    { session.sendKey(.ctrlD) }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .background(Color(white: 0.1))
    }

    // MARK: - 입력창

    private var inputBar: some View {
        HStack(spacing: 8) {
            // 슬래시 커맨드 버튼 (이슈 #9에서 구현)
            Button("/") {
                inputText = "/"
                inputFocused = true
            }
            .font(.system(.body, design: .monospaced).bold())
            .foregroundStyle(.secondary)
            .frame(width: 32)

            TextField("메시지 입력...", text: $inputText, axis: .vertical)
                .font(.system(.body, design: .monospaced))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .lineLimit(1...4)
                .focused($inputFocused)
                .onSubmit { sendMessage() }

            Button(action: sendMessage) {
                Image(systemName: "paperplane.fill")
                    .foregroundStyle(.tint)
                    .opacity(inputText.isEmpty ? 0.3 : 1.0)
            }
            .disabled(inputText.isEmpty)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(white: 0.12))
        .safeAreaPadding(.bottom)
    }

    // MARK: - 툴바

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("닫기") {
                session.stop()
                dismiss()
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            HStack(spacing: 16) {
                // 세션 상태 표시
                Circle()
                    .fill(session.isActive ? Color.green : Color.red)
                    .frame(width: 8, height: 8)

                // 바닥으로 스크롤 버튼 (사용자가 위로 스크롤 중일 때만 표시)
                if !isAtBottom {
                    Button {
                        isAtBottom = true
                    } label: {
                        Image(systemName: "arrow.down.circle.fill")
                            .foregroundStyle(.tint)
                    }
                }
            }
        }
    }

    // MARK: - Actions

    private func sendMessage() {
        guard !inputText.isEmpty else { return }
        session.sendLine(inputText)
        inputText = ""
    }
}

// MARK: - KeyButton

private struct KeyButton: View {
    let label: String
    let action: () -> Void

    init(_ label: String, action: @escaping () -> Void) {
        self.label = label
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color(white: 0.25))
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
    }
}
