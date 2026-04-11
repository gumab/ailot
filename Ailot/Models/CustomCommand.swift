import Foundation
import SwiftData

/// 사용자 정의 슬래시 커맨드
@Model
final class CustomCommand {
    var id: UUID
    var name: String       // 슬래시 없이 저장 (예: "reset")
    var text: String       // 실제 전송할 텍스트 (예: "/reset")
    var sortOrder: Int
    var createdAt: Date

    init(name: String, text: String, sortOrder: Int = 0) {
        self.id = UUID()
        self.name = name
        self.text = text
        self.sortOrder = sortOrder
        self.createdAt = Date()
    }
}
