import Foundation
import OSLog

/// 版の設定を、公開配信から読む。利用者や端末を見分ける値は送らない。
struct UpdateFeed: UpdateReading {
    static let timeout: TimeInterval = 10

    private let url: URL
    private let session: URLSession
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "update")

    /// - Parameter url: 公開用のビルドでは、このアプリの本番の ID のもの。開発用のビルドでは、動作確認用のもの。
    ///   `#if DEBUG` で分け、提出物に動作確認用のものを残さない
    init(url: URL, configuration: URLSessionConfiguration = .ephemeral) {
        self.url = url
        // 少しずつ届き続けるときも、全体をこの時間で打ち切る
        configuration.timeoutIntervalForResource = Self.timeout
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        session = URLSession(configuration: configuration)
    }

    var source: String { url.absoluteString }

    @concurrent
    func read() async -> UpdateAnswer {
        do {
            let (bytes, response) = try await session.bytes(for: URLRequest(url: url, timeoutInterval: Self.timeout))
            // 長すぎるときに、残りを受け取り続けない
            defer { bytes.task.cancel() }
            guard let response = response as? HTTPURLResponse else { return .failure }
            var body = Data()
            for try await byte in bytes.prefix(UpdateRecord.maxBodySize + 1) { body.append(byte) }
            return .response(status: response.statusCode, body: body)
        } catch {
            let error = error as NSError
            logger.notice("版の設定を読めなかった: \(error.domain, privacy: .public) \(error.code)")
            return .failure
        }
    }
}
