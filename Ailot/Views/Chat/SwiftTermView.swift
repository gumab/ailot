import SwiftUI
import SwiftTerm

/// SwiftTerm TerminalView를 SwiftUI로 래핑 — ANSI 렌더링 담당
/// 입력은 ChatView의 커스텀 툴바/입력창으로 처리, 이 뷰는 렌더링 전용
struct SwiftTermView: UIViewRepresentable {
    @ObservedObject var session: TmuxTerminalSession

    func makeUIView(context: Context) -> TerminalView {
        let tv = TerminalView(frame: .zero)
        tv.terminalDelegate = context.coordinator
        tv.nativeBackgroundColor = .black
        tv.nativeForegroundColor = .green
        tv.isUserInteractionEnabled = false
        return tv
    }

    func updateUIView(_ tv: TerminalView, context: Context) {
        let coordinator = context.coordinator
        let buffer = session.outputBuffer
        let totalBytes = buffer.count

        guard totalBytes > coordinator.lastFedByteCount else { return }

        let newSlice = ArraySlice(buffer[coordinator.lastFedByteCount...])
        tv.feed(byteArray: newSlice)
        coordinator.lastFedByteCount = totalBytes

        // Coordinator의 continuation 참조를 최신 상태로 동기화
        coordinator.inputContinuation = session.inputContinuation
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    // MARK: - Coordinator

    final class Coordinator: TerminalViewDelegate {
        var lastFedByteCount = 0
        /// TmuxTerminalSession.inputContinuation 참조 (updateUIView에서 동기화)
        var inputContinuation: AsyncStream<Data>.Continuation?

        // HW 키보드 등 SwiftTerm 내부 입력 → tmux로 전달
        func send(source: TerminalView, data: ArraySlice<UInt8>) {
            inputContinuation?.yield(Data(data))
        }

        func scrolled(source: TerminalView, position: Double) {}
        func setTerminalTitle(source: TerminalView, title: String) {}
        func sizeChanged(source: TerminalView, newCols: Int, newRows: Int) {}
        func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
        func rangeChanged(source: TerminalView, startY: Int, endY: Int) {}
        func clipboardCopy(source: TerminalView, content: Data) {}
        func iTermContent(source: TerminalView, content: ArraySlice<UInt8>) {}
        func bell(source: TerminalView) {}
        func requestOpenLink(source: TerminalView, link: String, params: [String: String]) {}
    }
}
