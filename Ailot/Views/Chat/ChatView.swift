import SwiftUI
import SwiftData

/// Claude Code 채팅 화면 — tmux 스트리밍 출력 + 입력
struct ChatView: View {
    @ObservedObject var session: TmuxTerminalSession
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Snippet.sortOrder) private var snippets: [Snippet]

    @StateObject private var approvalDetector = ApprovalDetector()

    @State private var inputText = ""
    @State private var isComposing = false
    @State private var isAtBottom = true
    @State private var showSnippetAdd = false
    @State private var showCommandPalette = false

    var body: some View {
        NavigationStack {
            ZStack {
                VStack(spacing: 0) {
                    outputArea
                    keyToolbar
                    inputBar
                }
                // ignoresSafeArea(.keyboard) 제거 — SwiftUI 기본 키보드 회피 사용

                // 승인 프롬프트 오버레이
                if let prompt = approvalDetector.currentPrompt {
                    ApprovalOverlayView(
                        prompt: prompt,
                        onChoice: { sendText in
                            session.sendLine(sendText)
                            approvalDetector.dismiss()
                        },
                        onDismiss: {
                            approvalDetector.dismiss()
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                    .animation(.easeOut(duration: 0.2), value: approvalDetector.currentPrompt != nil)
                }
            }
            .navigationTitle("Claude Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
        }
        .preferredColorScheme(.dark)
        .onChange(of: session.outputBuffer) { _, newBuffer in
            approvalDetector.update(outputBuffer: newBuffer)
        }
        .sheet(isPresented: $showSnippetAdd) {
            SnippetAddView()
        }
        .sheet(isPresented: $showCommandPalette) {
            SlashCommandPalette { text in
                session.sendLine(text)
            }
        }
    }

    // MARK: - 출력 영역

    private var outputArea: some View {
        SwiftTermView(session: session)
            .background(Color.black)
            .simultaneousGesture(
                DragGesture().onChanged { _ in isAtBottom = false }
            )
    }

    // MARK: - 특수키 + 스니펫 툴바

    private var keyToolbar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // 특수키
                KeyButton("ESC")    { session.sendKey(.escape) }
                KeyButton("Tab ⇥") { session.sendKey(.tab) }
                KeyButton("↑")     { session.sendKey(.arrowUp) }
                KeyButton("↓")     { session.sendKey(.arrowDown) }
                KeyButton("←")     { session.sendKey(.arrowLeft) }
                KeyButton("→")     { session.sendKey(.arrowRight) }
                KeyButton("^C")    { session.sendKey(.ctrlC) }
                KeyButton("^Z")    { session.sendKey(.ctrlZ) }
                KeyButton("^D")    { session.sendKey(.ctrlD) }

                // 구분선
                if !snippets.isEmpty {
                    Divider()
                        .frame(height: 20)
                        .padding(.horizontal, 4)
                }

                // 스니펫 버튼들
                ForEach(snippets) { snippet in
                    SnippetButton(snippet: snippet) {
                        session.sendLine(snippet.text)
                    } onDelete: {
                        modelContext.delete(snippet)
                    }
                }

                // 스니펫 추가 버튼
                Button {
                    showSnippetAdd = true
                } label: {
                    Image(systemName: "plus.circle")
                        .font(.system(.caption))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 5)
                        .background(Color(white: 0.2))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .background(Color(white: 0.1))
    }

    // MARK: - 입력창

    private var inputBar: some View {
        HStack(spacing: 8) {
            Button("/") {
                showCommandPalette = true
            }
            .font(.system(.body, design: .monospaced).bold())
            .foregroundStyle(.secondary)
            .frame(width: 32)

            KoreanSafeTextField(
                text: $inputText,
                isComposing: $isComposing,
                placeholder: "메시지 입력...",
                onSend: sendMessage
            )

            Button(action: sendMessage) {
                Image(systemName: "paperplane.fill")
                    .foregroundStyle(.tint)
                    .opacity(inputText.isEmpty || isComposing ? 0.3 : 1.0)
            }
            .disabled(inputText.isEmpty || isComposing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(white: 0.12))
        .padding(.bottom, 8) // home indicator 여백
    }

    // MARK: - 네비게이션 툴바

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
                Circle()
                    .fill(session.isActive ? Color.green : Color.red)
                    .frame(width: 8, height: 8)
                if !isAtBottom {
                    Button {
                        isAtBottom = true
                    } label: {
                        Image(systemName: "arrow.down.circle.fill")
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

// MARK: - SnippetButton

private struct SnippetButton: View {
    let snippet: Snippet
    let onTap: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(snippet.text.count > 12 ? String(snippet.text.prefix(12)) + "…" : snippet.text)
                .font(.system(.caption))
                .foregroundStyle(.yellow)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color(white: 0.2))
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .contextMenu {
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("삭제", systemImage: "trash")
            }
        }
    }
}

// MARK: - SnippetAddView

struct SnippetAddView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Snippet.sortOrder) private var snippets: [Snippet]

    @State private var newText = ""

    var body: some View {
        NavigationStack {
            List {
                Section("새 스니펫") {
                    HStack {
                        TextField("텍스트 입력 (예: 계속해, git commit)", text: $newText)
                            .autocorrectionDisabled()
                        Button("추가") {
                            addSnippet()
                        }
                        .disabled(newText.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }

                Section("저장된 스니펫") {
                    if snippets.isEmpty {
                        Text("스니펫 없음")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(snippets) { snippet in
                            Text(snippet.text)
                                .font(.system(.body, design: .monospaced))
                        }
                        .onDelete { offsets in
                            for i in offsets { modelContext.delete(snippets[i]) }
                        }
                    }
                }
            }
            .navigationTitle("스니펫 관리")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
    }

    private func addSnippet() {
        let text = newText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        let snippet = Snippet(text: text, sortOrder: snippets.count)
        modelContext.insert(snippet)
        newText = ""
    }
}
