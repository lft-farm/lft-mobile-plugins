import Foundation
import OSLog

/// 更新の記録を、アプリの設定に置く。
struct UpdateRecordDefaults: UpdateRecordStore {
    static let key = "updateRecord"

    /// `UserDefaults` は、どのスレッドから使ってもよい
    nonisolated(unsafe) private let defaults: UserDefaults
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "update")

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> UpdateRecord? {
        guard let data = defaults.data(forKey: Self.key) else { return nil }
        do {
            return try JSONDecoder().decode(UpdateRecord.self, from: data)
        } catch {
            logger.error("更新の記録が壊れているので、読み直す: \(error, privacy: .public)")
            return nil
        }
    }

    func save(_ record: UpdateRecord) {
        do {
            defaults.set(try JSONEncoder().encode(record), forKey: Self.key)
        } catch {
            logger.error("更新の記録を書けなかった: \(error, privacy: .public)")
        }
    }
}
