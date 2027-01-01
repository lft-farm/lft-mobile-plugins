import Foundation

/// 端末に残す、更新の記録。段階、次に読む時刻、知らせを出すかは、この記録と版と時刻だけで決まる。
struct UpdateRecord: Equatable, Codable, Sendable {
    /// 設定を読みに行くきっかけ
    enum Trigger: String, Codable, Sendable {
        /// 起動したか、前面に戻った
        case opened
        /// 前面に出したまま、時間がたった
        case elapsed
    }

    /// 間隔。秒で表す
    struct Intervals: Sendable {
        var afterSuccess: TimeInterval = 60 * 60
        var afterAttempt: TimeInterval = 60
        var afterPostponing: TimeInterval = 7 * 24 * 60 * 60
    }

    private struct Later: Equatable, Codable {
        let version: AppVersion
        let date: Date
    }

    /// 約束の応答は、長くても1 KB ほど
    static let maxBodySize = 16 * 1024

    /// 設定を読んだ先。変わったら、この記録は使わない
    let source: String
    private(set) var settings: UpdateSettings?
    private(set) var lastSuccess: Date?
    private(set) var lastAttempt: Date?
    private var later: [UpdateNotice.Kind: Later] = [:]

    init(source: String, settings: UpdateSettings? = nil, lastSuccess: Date? = nil, lastAttempt: Date? = nil) {
        self.source = source
        self.settings = settings
        self.lastSuccess = lastSuccess
        self.lastAttempt = lastAttempt
    }

    /// - Parameter version: アプリの版。読めなければ `nil`。比べられないので止めない
    func stage(of version: AppVersion?) -> UpdateStage {
        guard let version, let settings else { return .normal }
        if let stop = settings.stop, version < stop.minimum {
            return switch stop.enforcement {
            case .limit: .limit(minimum: stop.minimum)
            case .block: .block(minimum: stop.minimum)
            }
        }
        if let latest = settings.latest, version < latest { return .notice(latest: latest) }
        return .normal
    }

    /// 今、設定を読みに行くか。
    func shouldRead(_ trigger: Trigger, isStopped: Bool, now: Date, intervals: Intervals = Intervals()) -> Bool {
        switch trigger {
        case .opened:
            // 止まっている間は、解除にすぐ気づけるように、成功してから間がなくても読む
            hasPassed(intervals.afterAttempt, since: lastAttempt, now: now)
                && (isStopped || hasPassed(intervals.afterSuccess, since: lastSuccess, now: now))
        case .elapsed:
            // 止まった画面を開いたままの端末が、何度も読み続けないようにする
            hasPassed(intervals.afterSuccess, since: lastAttempt, now: now)
        }
    }

    /// 読みに行く前に呼ぶ。答えが来ないまま終わっても、すぐには読み直さない。
    mutating func startReading(at now: Date) {
        lastAttempt = now
    }

    /// 答えを受け取る。採用できないものは、保存済みの設定を変えない。
    mutating func receive(_ answer: UpdateAnswer, at now: Date) -> UpdateOutcome {
        guard case .response(let status, let body) = answer else { return .failed }
        switch status {
        case 200:
            guard body.count <= Self.maxBodySize,
                  let received = try? JSONDecoder().decode(UpdateSettings.self, from: body) else { return .malformed }
            if let settings, received.revision < settings.revision { return .older }
            settings = received
            lastSuccess = now
            return .adopted
        case 404:
            lastSuccess = now
            return .noSettings
        default:
            return .failed
        }
    }

    /// 今出す知らせ。
    func notice(for version: AppVersion?, now: Date, intervals: Intervals = Intervals()) -> UpdateNotice? {
        let notice: UpdateNotice
        switch stage(of: version) {
        case .normal, .block: return nil
        case .notice(let latest): notice = UpdateNotice(kind: .notice, version: latest)
        case .limit(let minimum): notice = UpdateNotice(kind: .limit, version: minimum)
        }
        guard let later = later[notice.kind], later.version == notice.version else { return notice }
        return hasPassed(intervals.afterPostponing, since: later.date, now: now) ? notice : nil
    }

    /// 「あとで」を選んだ。
    mutating func postpone(_ notice: UpdateNotice, at now: Date) {
        later[notice.kind] = Later(version: notice.version, date: now)
    }

    /// 端末の時計が戻って、前の時刻が先になっていたら、過ぎたとみなす
    private func hasPassed(_ interval: TimeInterval, since date: Date?, now: Date) -> Bool {
        guard let date, date <= now else { return true }
        return now.timeIntervalSince(date) >= interval
    }
}
