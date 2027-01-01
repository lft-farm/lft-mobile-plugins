import Foundation

/// 配信された、版の設定。端末に残すときも、配信と同じ形で書く。読み戻すときに、同じ検査を通すため。
struct UpdateSettings: Equatable, Sendable {
    enum Enforcement: String, Codable {
        /// 一部の機能だけを止める
        case limit
        /// アプリ全体を止める
        case block
    }

    /// `minimum` より古い版を止める。最低版と強さは、いつも一緒に決まる
    struct Stop: Equatable {
        let minimum: AppVersion
        let enforcement: Enforcement
    }

    /// 利用者に見せる理由
    struct Message: Equatable, Codable {
        let ja: String?   // swiftlint:disable:this identifier_name
        let en: String?   // swiftlint:disable:this identifier_name
    }

    /// 変更のたびに増える番号
    let revision: Int
    /// 案内版。これより古い版に、更新を案内する
    let latest: AppVersion?
    let stop: Stop?
    private let message: Message?

    /// - Parameter language: アプリが今使っている言語（`ja`、`en-US` など）。その言語の理由がなければ、別の言語で代えずに `nil` を返す
    func reason(language: String) -> String? {
        Locale.Language(identifier: language).languageCode == .japanese ? message?.ja : message?.en
    }
}

extension UpdateSettings: Codable {
    private static let schema = 1
    private static let maxMessageLength = 120

    private enum CodingKeys: CodingKey {
        case schema, revision, latest, minimum, enforcement, message
    }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        func check(_ isValid: Bool, _ key: CodingKeys) throws {
            guard !isValid else { return }
            throw DecodingError.dataCorruptedError(forKey: key, in: values, debugDescription: "約束と違う")
        }

        try check(values.decode(Int.self, forKey: .schema) == Self.schema, .schema)
        revision = try values.decode(Int.self, forKey: .revision)
        try check(revision >= 0, .revision)
        // `decodeIfPresent` は使わない。項目そのものがないことを、`null` と同じに扱ってしまう
        latest = try values.decode(AppVersion?.self, forKey: .latest)
        let minimum = try values.decode(AppVersion?.self, forKey: .minimum)
        let enforcement = try values.decode(Enforcement?.self, forKey: .enforcement)
        try check((minimum == nil) == (enforcement == nil), .enforcement)
        if let minimum, let enforcement {
            stop = Stop(minimum: minimum, enforcement: enforcement)
            try check(latest.map { $0 >= minimum } ?? true, .latest)
        } else {
            stop = nil
        }
        message = try values.decode(Message?.self, forKey: .message)
        if let message {
            let texts = [message.ja, message.en].compactMap(\.self)
            try check(!texts.isEmpty && texts.allSatisfy(Self.isOneLine), .message)
        }
    }

    func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(Self.schema, forKey: .schema)
        try values.encode(revision, forKey: .revision)
        try values.encode(latest, forKey: .latest)
        try values.encode(stop?.minimum, forKey: .minimum)
        try values.encode(stop?.enforcement, forKey: .enforcement)
        try values.encode(message, forKey: .message)
    }

    private static func isOneLine(_ text: String) -> Bool {
        text.unicodeScalars.count <= maxMessageLength
            && !text.unicodeScalars.contains {
                [.control, .lineSeparator, .paragraphSeparator].contains($0.properties.generalCategory)
            }
    }
}
