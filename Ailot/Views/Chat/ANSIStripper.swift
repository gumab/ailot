import Foundation

/// ANSI escape code 제거 유틸리티
/// 이슈 #7에서 실제 ANSI 렌더링으로 교체 예정
enum ANSIStripper {
    // ESC[...m 패턴 및 기타 제어문자 제거
    private static let ansiPattern = #"\x1B(?:[@-Z\\-_]|\[[0-?]*[ -/]*[@-~])"#
    private static let regex = try! NSRegularExpression(pattern: ansiPattern)

    static func strip(_ input: String) -> String {
        let range = NSRange(input.startIndex..., in: input)
        return regex.stringByReplacingMatches(in: input, range: range, withTemplate: "")
    }

    static func strip(_ data: Data) -> String {
        let raw = String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .isoLatin1)
            ?? ""
        return strip(raw)
    }
}
