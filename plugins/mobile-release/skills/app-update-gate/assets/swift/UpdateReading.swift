/// 版の設定を読みに行くもの。
protocol UpdateReading: Sendable {
    /// 読みに行く先。違う先から読んだ記録を、取り違えないために使う
    var source: String { get }

    @concurrent
    func read() async -> UpdateAnswer
}

/// 更新の記録の置き場。
protocol UpdateRecordStore: Sendable {
    /// まだないか、壊れていれば `nil`
    func load() -> UpdateRecord?

    /// 書けなくても、次に開いたときに読み直せばよいため、失敗は記録に残すだけにする
    func save(_ record: UpdateRecord)
}
