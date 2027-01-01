import Foundation

/// 今の版をどう扱うか。
enum UpdateStage: Equatable, Sendable {
    case normal
    /// 新しい版があることを知らせる
    case notice(latest: AppVersion)
    /// 一部の機能を止める
    case limit(minimum: AppVersion)
    /// アプリ全体を止める
    case block(minimum: AppVersion)

    var isStopped: Bool {
        switch self {
        case .normal, .notice: false
        case .limit, .block: true
        }
    }

    /// 記録に書く名前
    var name: String {
        switch self {
        case .normal: "normal"
        case .notice: "notice"
        case .limit: "limit"
        case .block: "block"
        }
    }
}

/// 「あとで」と「更新する」を選べる知らせ。
struct UpdateNotice: Equatable, Sendable {
    enum Kind: String, Codable, CodingKeyRepresentable {
        /// 新しい版の案内
        case notice
        /// 機能を止めたことの知らせ
        case limit
    }

    let kind: Kind
    /// 案内版か最低版。変わったら、「あとで」を選んでいても出し直す
    let version: AppVersion
}

/// 設定を読みに行った答え。
enum UpdateAnswer: Equatable, Sendable {
    case response(status: Int, body: Data)
    case failure

    /// 端末の記録に残す形。採用しなかったときに、配信と通信のどちらを調べるかがわかる。中身は書かない
    var summary: String {
        switch self {
        case .response(let status, let body): "\(status)、\(body.count) バイト"
        case .failure: "応答なし"
        }
    }
}

/// 答えをどう扱ったか。
enum UpdateOutcome: String, Codable, Sendable {
    case adopted
    /// 保存済みのものより古い。配信の反映が遅れると、変えた直後に前の設定が届くことがある
    case older
    /// 一度も設定されていない
    case noSettings
    case malformed
    case failed
}
