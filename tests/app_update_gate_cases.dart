// 共通のテストデータを、Flutter の見本に全件通す。`test_app_update_gate.py` が、見本と一緒に一時的なプロジェクトへ写して動かす。
// テストの名前は「項目: 名前」。項目ごとの件数を、Python の側で数える。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:update_gate_sample/app_version.dart';
import 'package:update_gate_sample/update_answer.dart';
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
    expect(record.settings?.toJson(), _settings(item['settings'])?.toJson());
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

  // データにはないが、画面から使うまとめ役も、ここで一緒にコンパイルして確かめる
  test('保存した停止は、通信する前から効く', () {
    final record = UpdateRecord(source: _Reader().source);
    record.receive(UpdateResponse(200, utf8.encode(jsonEncode(_block))), now);
    final gate = UpdateGate(version: '1.0.0', reader: _Reader(), store: _Store(jsonEncode(record.toJson())));
    expect(gate.isBlocked, isTrue);
    gate.dispose();
  });
}

const _block = {
  'schema': 1, 'revision': 1, 'latest': null, 'minimum': '2.0.0', 'enforcement': 'block', 'message': null, //
};

class _Reader implements UpdateReader {
  @override
  String get source => 'https://example.com/v1/test/ios';

  @override
  Future<UpdateAnswer> read() => throw StateError('通信しない');
}

class _Store implements UpdateRecordStore {
  _Store(this._saved);

  final String _saved;

  @override
  UpdateRecord load() => UpdateRecord.fromJson(jsonDecode(_saved) as Map<String, Object?>);

  @override
  Future<void> save(UpdateRecord record) => throw StateError('保存しない');
}

UpdateSettings? _settings(Object? json) => json == null ? null : UpdateSettings.fromJson(json);

DateTime? _date(Object? seconds) =>
    seconds == null ? null : DateTime.fromMillisecondsSinceEpoch((seconds as int) * 1000);
