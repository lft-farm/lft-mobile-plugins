import Foundation
import Observation
import OSLog

/// 版の設定を読み、今の版をどう扱うかを伝える。起動も操作も待たせず、読めなければ、前に読んだ設定で決める。
@MainActor
@Observable
final class UpdateGate {
    private(set) var record: UpdateRecord

    private let version: AppVersion?
    private let language: String
    private let reader: any UpdateReading
    private let store: any UpdateRecordStore
    private let intervals: UpdateRecord.Intervals
    private let now: () -> Date
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "update")
    @ObservationIgnored private var reading: Task<Void, Never>?

    /// - Parameter version: アプリの版。利用者に見せるもの
    /// - Parameter language: アプリが今使っている言語
    init(
        version: String,
        language: String,
        reader: any UpdateReading,
        store: any UpdateRecordStore,
        intervals: UpdateRecord.Intervals = .init(),
        now: @escaping () -> Date = { .now }
    ) {
        self.version = AppVersion(version)
        self.language = language
        self.reader = reader
        self.store = store
        self.intervals = intervals
        self.now = now
        let saved = store.load()
        record = if let saved, saved.source == reader.source { saved } else { UpdateRecord(source: reader.source) }
        if self.version == nil {
            logger.fault("アプリの版を読めないので、更新の案内も停止も効かない: \(version, privacy: .public)")
        }
    }

    private var stage: UpdateStage { record.stage(of: version) }
    /// 止める機能を使えないか。アプリ全体を止めているときも `true`
    var isStopped: Bool { stage.isStopped }
    /// 更新するまで、アプリ全体を使えないか
    var isBlocked: Bool {
        if case .block = stage { true } else { false }
    }
    /// 更新が必要な理由
    var reason: String? { record.settings?.reason(language: language) }
    /// 今出す知らせ
    var notice: UpdateNotice? { record.notice(for: version, now: now(), intervals: intervals) }

    /// 前面にいる間だけ呼ぶ。すぐに1回と、そのあとは1時間ごとに読む。取り消すと、次からは読まない
    func watch() async {
        read(.opened)
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(waitingTime))
            if !Task.isCancelled { read(.elapsed) }
        }
    }

    func postpone(_ notice: UpdateNotice) {
        record.postpone(notice, at: now())
        store.save(record)
    }

    /// 次に読むまでの時間。端末の時計が戻っていても、1回分より長くは待たない
    private var waitingTime: TimeInterval {
        let passed = record.lastAttempt.map { now().timeIntervalSince($0) } ?? 0
        return min(max(intervals.afterSuccess - passed, 0.01), intervals.afterSuccess)
    }

    /// 始めた読み取りは、見張りと切り離して、最後まで続ける。起動してすぐ、本人確認や許可の画面が前に出て、見張りが取り消されることがあるため
    private func read(_ trigger: UpdateRecord.Trigger) {
        guard reading == nil,
              record.shouldRead(trigger, isStopped: isStopped, now: now(), intervals: intervals) else { return }
        record.startReading(at: now())
        store.save(record)
        reading = Task { [weak self, reader] in
            let answer = await reader.read()
            self?.finishReading(answer)
        }
    }

    private func finishReading(_ answer: UpdateAnswer) {
        reading = nil
        let outcome = record.receive(answer, at: now())
        store.save(record)
        // 公開した版が正しい設定を読んでいるかを、端末の記録で確かめるため、いつも残す
        logger.notice("""
            版の設定を読んだ: \(outcome.rawValue, privacy: .public)（\(answer.summary, privacy: .public)）、\
            段階 \(self.stage.name, privacy: .public)、\
            番号 \(self.record.settings?.revision ?? 0, privacy: .public)
            """)
    }
}
