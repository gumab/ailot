import Foundation
import Citadel
import Crypto

/// SSH 연결 상태
enum SSHConnectionState: Equatable {
    case disconnected
    case connecting
    case connected
    case failed(String)

    static func == (lhs: SSHConnectionState, rhs: SSHConnectionState) -> Bool {
        switch (lhs, rhs) {
        case (.disconnected, .disconnected): return true
        case (.connecting, .connecting): return true
        case (.connected, .connected): return true
        case (.failed(let a), .failed(let b)): return a == b
        default: return false
        }
    }
}

/// SSH 연결 및 인증을 담당하는 서비스
@MainActor
final class SSHConnectionService: ObservableObject {

    @Published var connectionState: SSHConnectionState = .disconnected

    private(set) var client: SSHClient?

    // MARK: - 연결

    func connect(to profile: ServerProfile) async {
        connectionState = .connecting

        do {
            let credential = try KeychainService.load(forKey: profile.keychainKey)
            let authMethod = try makeAuthMethod(profile: profile, credential: credential)

            let settings = SSHClientSettings(
                host: profile.host,
                port: profile.port,
                authenticationMethod: authMethod,
                hostKeyValidator: .acceptAnything()  // TODO: Phase 2 — known_hosts 검증
            )

            let newClient = try await SSHClient.connect(to: settings)
            self.client = newClient
            connectionState = .connected

        } catch {
            connectionState = .failed(error.localizedDescription)
        }
    }

    func disconnect() {
        // SSHClient은 Sendable 미준수 — @unchecked Sendable 래퍼로 Task에 전달
        final class Box: @unchecked Sendable { let value: SSHClient; init(_ v: SSHClient) { value = v } }
        let box = client.map { Box($0) }
        client = nil
        connectionState = .disconnected
        Task { try? await box?.value.close() }
    }

    // MARK: - 인증 방식 생성

    private func makeAuthMethod(
        profile: ServerProfile,
        credential: String
    ) throws -> @Sendable () -> SSHAuthenticationMethod {
        switch profile.authTypeEnum {
        case .password:
            let username = profile.username
            let password = credential
            return { .passwordBased(username: username, password: password) }

        case .sshKey:
            // PEM 형식 파싱: Ed25519 우선, 나머지는 추후 지원
            let key = try parseEd25519Key(pem: credential)
            let username = profile.username
            return { .ed25519(username: username, privateKey: key) }
        }
    }

    private func parseEd25519Key(pem: String) throws -> Curve25519.Signing.PrivateKey {
        // OpenSSH 포맷의 Ed25519 키는 raw bytes로 저장됨
        // swift-crypto는 raw representation으로 초기화 지원
        let trimmed = pem.trimmingCharacters(in: .whitespacesAndNewlines)

        // PEM 헤더/푸터 제거 후 base64 디코딩
        let lines = trimmed.components(separatedBy: "\n")
            .filter { !$0.hasPrefix("-----") }
        let base64 = lines.joined()

        guard let data = Data(base64Encoded: base64, options: .ignoreUnknownCharacters) else {
            throw SSHError.keyParsingFailed("Base64 디코딩 실패")
        }

        // OpenSSH Ed25519 private key: 마지막 32 bytes가 private key seed
        guard data.count >= 32 else {
            throw SSHError.keyParsingFailed("키 데이터가 너무 짧습니다")
        }
        let seed = data.suffix(32)

        do {
            return try Curve25519.Signing.PrivateKey(rawRepresentation: seed)
        } catch {
            throw SSHError.keyParsingFailed("Ed25519 키 파싱 실패: \(error.localizedDescription)")
        }
    }

    // MARK: - Errors

    enum SSHError: LocalizedError {
        case unsupportedKeyFormat
        case keyParsingFailed(String)

        var errorDescription: String? {
            switch self {
            case .unsupportedKeyFormat:
                return "지원하지 않는 SSH 키 형식입니다. Ed25519 키를 사용하세요."
            case .keyParsingFailed(let reason):
                return "SSH 키 파싱 실패: \(reason)"
            }
        }
    }
}
