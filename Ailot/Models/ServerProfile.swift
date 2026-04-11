import Foundation
import SwiftData

/// SSH 서버 접속 정보
@Model
final class ServerProfile {
    var id: UUID
    var name: String
    var host: String
    var port: Int
    var username: String
    /// 인증 방식: "password" 또는 "key"
    var authType: String
    var isFavorite: Bool
    var lastConnectedAt: Date?
    var createdAt: Date

    init(
        name: String,
        host: String,
        port: Int = 22,
        username: String,
        authType: AuthType = .password,
        isFavorite: Bool = false
    ) {
        self.id = UUID()
        self.name = name
        self.host = host
        self.port = port
        self.username = username
        self.authType = authType.rawValue
        self.isFavorite = isFavorite
        self.createdAt = Date()
    }

    enum AuthType: String, CaseIterable {
        case password
        case sshKey = "key"

        var displayName: String {
            switch self {
            case .password: return "비밀번호"
            case .sshKey: return "SSH 키"
            }
        }
    }

    var authTypeEnum: AuthType {
        AuthType(rawValue: authType) ?? .password
    }

    /// Keychain에 저장할 때 사용하는 식별 키
    var keychainKey: String {
        "ailot.credential.\(id.uuidString)"
    }
}
