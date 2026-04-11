import SwiftUI

/// Claude Code 승인 프롬프트 오버레이
struct ApprovalOverlayView: View {
    let prompt: ApprovalDetector.DetectedPrompt
    let onChoice: (String) -> Void   // sendText 전달
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            // 반투명 배경
            Color.black.opacity(0.6)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            // 카드
            VStack(spacing: 0) {
                header
                Divider().background(Color(white: 0.3))
                choiceButtons
            }
            .background(Color(white: 0.13))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.5), radius: 20)
            .padding(.horizontal, 24)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "bolt.fill")
                    .foregroundStyle(.yellow)
                Text(prompt.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color(white: 0.5))
                        .font(.title3)
                }
            }

            if !prompt.detail.isEmpty {
                Text(prompt.detail)
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(Color(white: 0.8))
                    .lineLimit(4)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(white: 0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(20)
    }

    // MARK: - Choice Buttons

    private var choiceButtons: some View {
        HStack(spacing: 12) {
            ForEach(prompt.choices) { choice in
                Button {
                    onChoice(choice.sendText)
                } label: {
                    Text(choice.label)
                        .font(.system(.body, weight: .semibold))
                        .foregroundStyle(choiceForeground(choice.sendText))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(choiceBackground(choice.sendText))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding(16)
    }

    private func choiceBackground(_ sendText: String) -> Color {
        switch sendText {
        case "y": return Color.green.opacity(0.25)
        case "n": return Color.red.opacity(0.2)
        case "a": return Color.blue.opacity(0.2)
        default:  return Color(white: 0.2)
        }
    }

    private func choiceForeground(_ sendText: String) -> Color {
        switch sendText {
        case "y": return .green
        case "n": return .red
        case "a": return .blue
        default:  return .white
        }
    }
}
