import SwiftUI

/// tmux 세션 터미널 화면 — raw stdout 스트리밍 표시 + 입력 전송
/// (이슈 #6에서 ANSI 렌더링으로 교체 예정, 현재는 텍스트 뷰)
struct TmuxTerminalView: View {
    @ObservedObject var session: TmuxTerminalSession
    @Environment(\.dismiss) private var dismiss

    @State private var inputText = ""
    @FocusState private var inputFocused: Bool

    // stdout을 String으로 변환 (손실 허용)
    private var outputText: String {
        String(data: session.outputBuffer, encoding: .utf8)
            ?? String(data: session.outputBuffer, encoding: .isoLatin1)
            ?? ""
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 터미널 출력 영역
                ScrollViewReader { proxy in
                    ScrollView {
                        Text(outputText)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.green)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .id("bottom")
                    }
                    .background(Color.black)
                    .onChange(of: session.outputBuffer) { _, _ in
                        withAnimation(.none) {
                            proxy.scrollTo("bottom", anchor: .bottom)
                        }
                    }
                }

                Divider()

                // 입력 툴바
                inputBar
            }
            .navigationTitle("Terminal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") {
                        session.stop()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Ctrl+C") {
                            Task { try? await session.sendKey(.ctrlC) }
                        }
                        Button("Ctrl+D") {
                            Task { try? await session.sendKey(.ctrlD) }
                        }
                        Button("ESC") {
                            Task { try? await session.sendKey(.escape) }
                        }
                    } label: {
                        Image(systemName: "keyboard")
                    }
                }
            }
            .onAppear {
                inputFocused = true
            }
        }
        .preferredColorScheme(.dark)
    }

    private var inputBar: some View {
        HStack(spacing: 8) {
            // 특수키 버튼들
            Button { Task { try? await session.sendKey(.escape) } } label: {
                Text("ESC").font(.caption.monospaced()).frame(width: 36, height: 32)
            }
            .buttonStyle(.bordered)

            Button { Task { try? await session.sendKey(.tab) } } label: {
                Text("⇥").font(.caption).frame(width: 32, height: 32)
            }
            .buttonStyle(.bordered)

            // 텍스트 입력
            TextField("입력", text: $inputText)
                .font(.system(.body, design: .monospaced))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($inputFocused)
                .onSubmit {
                    Task {
                        try? await session.send(inputText + "\n")
                        inputText = ""
                    }
                }

            // 전송 버튼
            Button {
                Task {
                    try? await session.send(inputText + "\n")
                    inputText = ""
                }
            } label: {
                Image(systemName: "paperplane.fill")
            }
            .disabled(inputText.isEmpty)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(uiColor: .systemBackground))
    }
}
