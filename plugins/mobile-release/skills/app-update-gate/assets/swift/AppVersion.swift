/// アプリの版。足りない数字は 0 とみなすので、`1.18` と `1.18.0` は同じ。
struct AppVersion: Hashable, Comparable, Sendable {
    private static let maxCount = 3
    private static let maxDigits = 9

    private let numbers: [Int]

    /// 半角の数字を1〜3個、ドットでつないだものだけを読む。`-beta` などが付いたものは、比べ方が決まらないので読まない
    init?(_ text: String) {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= Self.maxCount, parts.allSatisfy(Self.isNumber) else { return nil }
        let numbers = parts.compactMap { Int($0) }
        self.numbers = numbers + Array(repeating: 0, count: Self.maxCount - numbers.count)
    }

    static func < (left: AppVersion, right: AppVersion) -> Bool {
        left.numbers.lexicographicallyPrecedes(right.numbers)
    }

    private static func isNumber(_ part: Substring) -> Bool {
        (1...maxDigits).contains(part.utf8.count) && part.utf8.allSatisfy { (0x30...0x39).contains($0) }
    }
}

extension AppVersion: Codable {
    init(from decoder: any Decoder) throws {
        let value = try decoder.singleValueContainer()
        guard let version = AppVersion(try value.decode(String.self)) else {
            throw DecodingError.dataCorruptedError(in: value, debugDescription: "版を読めない")
        }
        self = version
    }

    func encode(to encoder: any Encoder) throws {
        var value = encoder.singleValueContainer()
        try value.encode(numbers.map(String.init).joined(separator: "."))
    }
}
