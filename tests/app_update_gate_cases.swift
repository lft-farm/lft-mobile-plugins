// 共通のテストデータを、Swift の見本に全件通す。`test_app_update_gate.py` が見本と一緒にコンパイルする。
// 使い方: <実行ファイル> <cases.json>。項目ごとの件数を1行の JSON で出し、合わないものを標準エラーに書く。
import Foundation

struct Cases: Decodable {
    struct Comparison: Decodable {
        let left: String, right: String, result: Int

        init(from decoder: any Decoder) throws {
            var values = try decoder.unkeyedContainer()
            left = try values.decode(String.self)
            right = try values.decode(String.self)
            result = try values.decode(Int.self)
        }
    }
    struct Stage: Decodable { let name: String, version: String, settings: UpdateSettings?, stage: String }
    struct Answer: Decodable {
        let name: String, saved: UpdateSettings?, status: Int?, body: String
        let outcome: UpdateOutcome, settings: UpdateSettings?
    }
    struct Read: Decodable {
        let name: String, trigger: UpdateRecord.Trigger, stopped: Bool
        let lastSuccess: TimeInterval?, lastAttempt: TimeInterval?, reads: Bool
    }
    struct Notice: Decodable {
        struct Later: Decodable { let kind: UpdateNotice.Kind, version: AppVersion, postponedAt: TimeInterval }
        let name: String, version: String, settings: UpdateSettings, later: [Later], shows: UpdateNotice.Kind?
    }

    let now: TimeInterval
    let compare: [Comparison], unreadable: [String], stages: [Stage], answers: [Answer], reads: [Read], notices: [Notice]
}

var failures: [String] = []
@MainActor func expect(_ isMet: Bool, _ name: String) {
    if !isMet { failures.append(name) }
}

let cases = try JSONDecoder().decode(Cases.self, from: Data(contentsOf: URL(filePath: CommandLine.arguments[1])))
let now = Date(timeIntervalSince1970: cases.now)

for item in cases.compare {
    guard let left = AppVersion(item.left), let right = AppVersion(item.right) else {
        failures.append("compare: \(item.left) と \(item.right) を読めない")
        continue
    }
    expect((left < right ? -1 : left > right ? 1 : 0) == item.result, "compare: \(item.left) と \(item.right)")
}
for text in cases.unreadable { expect(AppVersion(text) == nil, "unreadable: \(text)") }
for item in cases.stages {
    let record = UpdateRecord(source: "", settings: item.settings)
    expect(record.stage(of: AppVersion(item.version)).name == item.stage, "stages: \(item.name)")
}
for item in cases.answers {
    var record = UpdateRecord(source: "", settings: item.saved)
    let answer = item.status.map { UpdateAnswer.response(status: $0, body: Data(item.body.utf8)) } ?? .failure
    expect(record.receive(answer, at: now) == item.outcome, "answers: \(item.name)（扱い）")
    expect(record.settings == item.settings, "answers: \(item.name)（保存した設定）")
    let isSuccess = [.adopted, .noSettings].contains(item.outcome)
    expect(record.lastSuccess == (isSuccess ? now : nil), "answers: \(item.name)（成功に数えるか）")
}
for item in cases.reads {
    let record = UpdateRecord(
        source: "", lastSuccess: item.lastSuccess.map(Date.init(timeIntervalSince1970:)),
        lastAttempt: item.lastAttempt.map(Date.init(timeIntervalSince1970:))
    )
    expect(record.shouldRead(item.trigger, isStopped: item.stopped, now: now) == item.reads, "reads: \(item.name)")
}
for item in cases.notices {
    var record = UpdateRecord(source: "", settings: item.settings)
    for later in item.later {
        record.postpone(
            UpdateNotice(kind: later.kind, version: later.version), at: Date(timeIntervalSince1970: later.postponedAt)
        )
    }
    expect(record.notice(for: AppVersion(item.version), now: now)?.kind == item.shows, "notices: \(item.name)")
}

let counts = [
    "compare": cases.compare.count, "unreadable": cases.unreadable.count, "stages": cases.stages.count,
    "answers": cases.answers.count, "reads": cases.reads.count, "notices": cases.notices.count
]
print(String(decoding: try JSONEncoder().encode(counts), as: UTF8.self))
for failure in failures { FileHandle.standardError.write(Data("\(failure)\n".utf8)) }
exit(failures.isEmpty ? 0 : 1)
