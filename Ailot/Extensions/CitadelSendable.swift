import Citadel

// Citadel은 Swift 6 Sendable 어노테이션이 없음.
// SSHClient/TTYStdinWriter/TTYOutput 모두 NIO 이벤트루프로 내부 thread-safety 보장.
extension SSHClient: @unchecked Sendable {}
extension TTYStdinWriter: @unchecked Sendable {}
extension TTYOutput: @unchecked Sendable {}
