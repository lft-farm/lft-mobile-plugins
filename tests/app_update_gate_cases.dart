// 共通のテストデータを、Flutter の見本に全件通す。`test_app_update_gate.py` が、見本と一緒に一時的なプロジェクトへ写して動かす。
// テストの名前は「項目: 名前」。項目ごとの件数を、Python の側で数える。
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:update_gate_sample/app_version.dart';
import 'package:update_gate_sample/update_answer.dart';
import 'package:update_gate_sample/update_destinations.dart';
import 'package:update_gate_sample/update_feed.dart';
import 'package:update_gate_sample/update_gate.dart';
import 'package:update_gate_sample/update_record.dart';
import 'package:update_gate_sample/update_record_store.dart';
import 'package:update_gate_sample/update_settings.dart';

void main() {
  final cases = jsonDecode(File('test/cases.json').readAsStringSync()) as Map<String, Object?>;
  final now = _date(cases['now'])!;

  for (final item in (cases['compare']! as List<Object?>).cast<List<Object?>>()) {
    final [left, right, result] = item;
    test('compare: $left と $right', () {
      final a = AppVersion.tryParse(left! as String)!;
      final b = AppVersion.tryParse(right! as String)!;
      expect(a.compareTo(b), result);
      expect(a < b, result == -1);
      expect(a == b, result == 0);
    });
  }

  for (final text in (cases['unreadable']! as List<Object?>).cast<String>()) {
    test('unreadable: ${jsonEncode(text)}', () => expect(AppVersion.tryParse(text), isNull));
  }

  void each(String group, void Function(Map<String, Object?> item) body) {
    for (final item in (cases[group]! as List<Object?>).cast<Map<String, Object?>>()) {
      test('$group: ${item['name']}', () => body(item));
    }
  }

  each('stages', (item) {
    final record = UpdateRecord(source: '', settings: _settings(item['settings']));
    expect(record.stageOf(AppVersion.tryParse(item['version']! as String)).name, item['stage']);
  });

  each('answers', (item) {
    final record = UpdateRecord(source: '', settings: _settings(item['saved']));
    final status = item['status'] as int?;
    final outcome = record.receive(
      status == null ? const UpdateFailure('') : UpdateResponse(status, utf8.encode(item['body']! as String)),
      now,
    );
    expect(outcome.name, item['outcome']);
    // 見本で読み直したものとではなく、データとじかに比べる。理由の欠落なども見つけるため
    expect(record.settings?.toJson(), item['settings']);
    final isSuccess = const ['adopted', 'noSettings'].contains(item['outcome']);
    expect(record.lastSuccess, isSuccess ? now : null);
  });

  each('reads', (item) {
    final record = UpdateRecord(
      source: '',
      lastSuccess: _date(item['lastSuccess']),
      lastAttempt: _date(item['lastAttempt']),
    );
    final trigger = UpdateTrigger.values.byName(item['trigger']! as String);
    expect(record.shouldRead(trigger, isStopped: item['stopped']! as bool, now: now), item['reads']);
  });

  each('notices', (item) {
    final record = UpdateRecord(source: '', settings: _settings(item['settings']));
    for (final later in (item['later']! as List<Object?>).cast<Map<String, Object?>>()) {
      final kind = UpdateNoticeKind.values.byName(later['kind']! as String);
      final version = AppVersion.tryParse(later['version']! as String)!;
      record.postpone(UpdateNotice(kind, version), _date(later['postponedAt'])!);
    }
    final notice = record.noticeFor(AppVersion.tryParse(item['version']! as String), now: now);
    expect(notice?.kind.name, item['shows']);
  });

  // ここから下は、データにない決まりと、通信、保存、画面をつなぐ部分

  test('応答は16,384バイトまで読む', () {
    const body = '{"schema":1,"revision":1,"latest":null,"minimum":null,"enforcement":null,"message":null}';
    UpdateOutcome receive(int length) =>
        UpdateRecord(source: '').receive(UpdateResponse(200, utf8.encode(body.padRight(length))), now);
    expect(receive(16384), UpdateOutcome.adopted);
    expect(receive(16385), UpdateOutcome.malformed);
  });

  testWidgets('少しずつ届き続けても、合計10秒で打ち切る', (tester) async {
    final body = StreamController<List<int>>();
    final client = MockClient.streaming((_, __) async => http.StreamedResponse(body.stream, 200));
    UpdateAnswer? answer;
    unawaited(UpdateFeed(Uri.https('example.com'), newClient: () => client).read().then((value) => answer = value));
    for (var second = 1; second <= 9; second++) {
      await tester.pump(const Duration(seconds: 1));
      body.add([0x20]);
    }
    expect(answer, isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(answer, isA<UpdateFailure>());
  });

  // Python の側で、公開用と同じ定数と差し替えの値を渡して、もう一度動かす
  test('接続先: 公開用は本番の ID を読み、差し替えられない。開発用は動作確認用を読む', () {
    String? path(Uri? url) => url?.path;
    expect(path(UpdateDestinations.productionFeedFor(TargetPlatform.iOS)), '/v1/apple/APP_STORE_ID');
    expect(path(UpdateDestinations.productionFeedFor(TargetPlatform.android)), '/v1/play/com.example.app');
    expect(path(UpdateDestinations.feedFor(TargetPlatform.iOS)),
        kReleaseMode ? '/v1/apple/APP_STORE_ID' : '/v1/test/ios');
    expect(path(UpdateDestinations.feedFor(TargetPlatform.android)),
        kReleaseMode ? '/v1/play/com.example.app' : '/v1/test/android');
    expect(UpdateDestinations.intervals.afterSuccess, const Duration(hours: 1));
  });

  test('違う先から読んだ記録は使わない。「あとで」は読み戻しても効く', () async {
    SharedPreferences.setMockInitialValues({});
    final store = PreferencesUpdateRecordStore(await SharedPreferences.getInstance());
    final reader = _Reader()..respond({'revision': 1, 'latest': '2.0.0', 'minimum': null, 'enforcement': null, 'message': null});
    UpdateGate open() => UpdateGate(version: '1.0.0', reader: reader, store: store, now: () => now);

    final first = open();
    await first.readNow();
    first.postpone(first.notice!);
    final second = open();
    expect((second.stage, second.notice), (UpdateStage.notice, null));
    reader.source = 'https://example.com/v1/test/android';
    expect(open().stage, UpdateStage.normal);
  });

  testWidgets('読んだ停止は、通信できない次の起動でも効き、解除を読むと解ける', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = PreferencesUpdateRecordStore(await SharedPreferences.getInstance());
    final reader = _Reader();
    var time = now;
    UpdateGate open() => UpdateGate(version: '1.0.0', reader: reader, store: store, now: () => time);

    final first = open();
    reader.respond({
      'revision': 1, 'minimum': '2.0.0', 'enforcement': 'block', 'message': {'ja': '理由', 'en': null}, //
    });
    first.watch();
    expect(first.isBlocked, isFalse, reason: '通信を待たない');
    await tester.pump();
    expect(first.isBlocked, isTrue);
    first.dispose();

    reader.answer = const UpdateFailure('');
    time = time.add(const Duration(minutes: 1));
    final second = open();
    expect(second.isBlocked, isTrue, reason: '通信する前から効く');
    expect(second.reasonFor(const Locale('ja')), '理由');
    expect(second.reasonFor(const Locale('en')), isNull, reason: '別の言語で代えない');
    var changes = 0;
    second.addListener(() => changes++);
    second.watch();
    await tester.pump();
    expect((second.isBlocked, changes, reader.reads), (true, 0, 2), reason: '通信できなくても続く');

    reader.respond({'revision': 2, 'minimum': null, 'enforcement': null, 'message': null});
    time = time.add(const Duration(hours: 1));
    await tester.pump(const Duration(hours: 1));
    expect((second.isStopped, changes, reader.reads), (false, 1, 3), reason: '前面のまま1時間で読み直す');
    second.dispose();
  });
}

class _Reader implements UpdateReader {
  UpdateAnswer answer = const UpdateFailure('');
  int reads = 0;

  void respond(Map<String, Object?> settings) =>
      answer = UpdateResponse(200, utf8.encode(jsonEncode({'schema': 1, 'latest': null, ...settings})));

  @override
  String source = 'https://example.com/v1/test/ios';

  @override
  Future<UpdateAnswer> read() async {
    reads++;
    return answer;
  }
}

UpdateSettings? _settings(Object? json) => json == null ? null : UpdateSettings.fromJson(json);

DateTime? _date(Object? seconds) =>
    seconds == null ? null : DateTime.fromMillisecondsSinceEpoch((seconds as int) * 1000);
