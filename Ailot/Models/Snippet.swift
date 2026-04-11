import Foundation
import SwiftData

/// 자주 쓰는 텍스트 스니펫 — 툴바에서 원터치 전송
@Model
final class Snippet {
    var id: UUID
    var text: String
    var sortOrder: Int
    var createdAt: Date

    init(text: String, sortOrder: Int = 0) {
        self.id = UUID()
        self.text = text
        self.sortOrder = sortOrder
        self.createdAt = Date()
    }
}
