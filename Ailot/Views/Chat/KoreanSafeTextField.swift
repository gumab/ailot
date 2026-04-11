import SwiftUI
import UIKit

/// 한국어 IME 안전 텍스트 필드
/// markedTextRange(조합 중) 상태를 감지해 완성된 텍스트만 바인딩/전송
struct KoreanSafeTextField: UIViewRepresentable {
    @Binding var text: String
    @Binding var isComposing: Bool
    let placeholder: String
    let onSend: () -> Void

    func makeUIView(context: Context) -> UITextField {
        let tf = UITextField()
        tf.delegate = context.coordinator
        tf.placeholder = placeholder
        tf.font = UIFont.monospacedSystemFont(ofSize: 16, weight: .regular)
        tf.textColor = .white
        tf.autocorrectionType = .no          // 자동완성 끔
        tf.autocapitalizationType = .none    // 자동 대문자 끔
        tf.spellCheckingType = .no
        tf.smartQuotesType = .no
        tf.smartDashesType = .no
        tf.returnKeyType = .send
        tf.keyboardAppearance = .dark
        tf.addTarget(context.coordinator,
                     action: #selector(Coordinator.textChanged),
                     for: .editingChanged)
        return tf
    }

    func updateUIView(_ tf: UITextField, context: Context) {
        // IME 조합 중에는 외부 바인딩 변경을 TextField에 반영하지 않음
        guard tf.markedTextRange == nil else { return }
        if tf.text != text { tf.text = text }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    // MARK: - Coordinator

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: KoreanSafeTextField

        init(_ parent: KoreanSafeTextField) { self.parent = parent }

        @objc func textChanged(_ tf: UITextField) {
            let composing = tf.markedTextRange != nil
            parent.isComposing = composing
            // 조합 중이 아닐 때만 바인딩 업데이트
            if !composing {
                parent.text = tf.text ?? ""
            }
        }

        func textFieldDidEndEditing(_ tf: UITextField) {
            // 포커스 잃으면 조합 자동 완료 → 바인딩 동기화
            parent.isComposing = false
            parent.text = tf.text ?? ""
        }

        func textFieldShouldReturn(_ tf: UITextField) -> Bool {
            // Return 키 → 조합 완료 후 전송
            if tf.markedTextRange != nil {
                // 조합 중이면 먼저 커밋
                tf.unmarkText()
                parent.text = tf.text ?? ""
            }
            parent.onSend()
            return false
        }
    }
}
