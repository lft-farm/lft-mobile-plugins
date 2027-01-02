import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'app_version.dart';
import 'update_answer.dart';
import 'update_settings.dart';

/// 今の版をどう扱うか。
enum UpdateStage {
  normal,

  /// 新しい版があることを知らせる
  notice,

  /// 一部の機能を止める
  limit,

  /// アプリ全体を止める
  block;

  bool get isStopped => this == limit || this == block;
}

/// 「あとで」と「更新する」を選べる知らせの種類。
enum UpdateNoticeKind {
  /// 新しい版の案内
  notice,

  /// 機能を止めたことの知らせ
  limit,
}

/// 「あとで」と「更新する」を選べる知らせ。
@immutable
class UpdateNotice {
  const UpdateNotice(this.kind, this.version);

  final UpdateNoticeKind kind;

  /// 案内版か最低版。変わったら、「あとで」を選んでいても出し直す
  final AppVersion version;

  @override
  bool operator ==(Object other) =>
      other is UpdateNotice && other.kind == kind && other.version == version;

  @override
  int get hashCode => Object.hash(kind, version);
}

/// 設定を読みに行くきっかけ。
enum UpdateTrigger {
  /// 起動したか、前面に戻った
  opened,

  /// 前面に出したまま、時間がたった
  elapsed,
}

/// 読む間隔と、「あとで」の長さ。
@immutable
class UpdateIntervals {
  const UpdateIntervals({
    this.afterSuccess = const Duration(hours: 1),
    this.afterAttempt = const Duration(minutes: 1),
    this.afterPostponing = const Duration(days: 7),
  });

  final Duration afterSuccess;
  final Duration afterAttempt;
  final Duration afterPostponing;
}

/// 端末に残す、更新の記録。
///
/// 段階、次に読む時刻、知らせを出すかは、この記録と版と時刻だけで決まる。
class UpdateRecord {
  UpdateRecord({
    required this.source,
    UpdateSettings? settings,
    DateTime? lastSuccess,
    DateTime? lastAttempt,
  }) : _settings = settings,
       _lastSuccess = lastSuccess,
       _lastAttempt = lastAttempt;

  /// 壊れていれば例外を投げる。
  factory UpdateRecord.fromJson(Map<String, Object?> json) {
    final settings = json['settings'];
    final later = json['later']! as Map<String, Object?>;
    return UpdateRecord(
        source: json['source']! as String,
        settings: settings == null ? null : UpdateSettings.fromJson(settings),
        lastSuccess: _date(json['lastSuccess']),
        lastAttempt: _date(json['lastAttempt']),
      )
      .._later.addAll({
        for (final MapEntry(:key, :value) in later.entries)
          UpdateNoticeKind.values.byName(key): _readLater(value),
      });
  }

  /// 約束の応答は、長くても 1 KB ほど
  static const int maxBodySize = 16 * 1024;

  /// 設定を読んだ先。変わったら、この記録は使わない
  final String source;

  UpdateSettings? _settings;
  DateTime? _lastSuccess;
  DateTime? _lastAttempt;
  final Map<UpdateNoticeKind, ({AppVersion version, DateTime at})> _later = {};

  UpdateSettings? get settings => _settings;
  DateTime? get lastSuccess => _lastSuccess;
  DateTime? get lastAttempt => _lastAttempt;

  Map<String, Object?> toJson() => {
    'source': source,
    'settings': _settings?.toJson(),
    'lastSuccess': _lastSuccess?.millisecondsSinceEpoch,
    'lastAttempt': _lastAttempt?.millisecondsSinceEpoch,
    'later': {
      for (final MapEntry(:key, :value) in _later.entries)
        key.name: {
          'version': value.version.toString(),
          'at': value.at.millisecondsSinceEpoch,
        },
    },
  };

  /// [version] はアプリの版。読めなければ null で、比べられないので止めない。
  UpdateStage stageOf(AppVersion? version) {
    final settings = _settings;
    if (version == null || settings == null) return UpdateStage.normal;
    if (settings.stop case (:final minimum, :final enforcement)
        when version < minimum) {
      return switch (enforcement) {
        UpdateEnforcement.limit => UpdateStage.limit,
        UpdateEnforcement.block => UpdateStage.block,
      };
    }
    if (settings.latest case final latest? when version < latest) {
      return UpdateStage.notice;
    }
    return UpdateStage.normal;
  }

  /// 今、設定を読みに行くか。
  bool shouldRead(
    UpdateTrigger trigger, {
    required bool isStopped,
    required DateTime now,
    UpdateIntervals intervals = const UpdateIntervals(),
  }) => switch (trigger) {
    // 止まっている間は、解除にすぐ気づけるように、成功してから間がなくても読む
    UpdateTrigger.opened =>
      _hasPassed(intervals.afterAttempt, since: _lastAttempt, now: now) &&
          (isStopped ||
              _hasPassed(
                intervals.afterSuccess,
                since: _lastSuccess,
                now: now,
              )),
    // 止まった画面を開いたままの端末が、何度も読み続けないようにする
    UpdateTrigger.elapsed => _hasPassed(
      intervals.afterSuccess,
      since: _lastAttempt,
      now: now,
    ),
  };

  /// 読みに行く前に呼ぶ。答えが来ないまま終わっても、すぐには読み直さない。
  void startReading(DateTime now) => _lastAttempt = now;

  /// 答えを受け取る。採用できないものは、保存済みの設定を変えない。
  UpdateOutcome receive(UpdateAnswer answer, DateTime now) {
    switch (answer) {
      case UpdateResponse(status: 200, :final body):
        final received = _decode(body);
        if (received == null) return UpdateOutcome.malformed;
        if (_settings case final saved?
            when received.revision < saved.revision) {
          return UpdateOutcome.older;
        }
        _settings = received;
        _lastSuccess = now;
        return UpdateOutcome.adopted;
      case UpdateResponse(status: 404):
        _lastSuccess = now;
        return UpdateOutcome.noSettings;
      case UpdateResponse() || UpdateFailure():
        return UpdateOutcome.failed;
    }
  }

  /// 今出す知らせ。
  UpdateNotice? noticeFor(
    AppVersion? version, {
    required DateTime now,
    UpdateIntervals intervals = const UpdateIntervals(),
  }) {
    final notice = switch (stageOf(version)) {
      UpdateStage.normal || UpdateStage.block => null,
      UpdateStage.notice => UpdateNotice(
        UpdateNoticeKind.notice,
        _settings!.latest!,
      ),
      UpdateStage.limit => UpdateNotice(
        UpdateNoticeKind.limit,
        _settings!.stop!.minimum,
      ),
    };
    if (notice == null) return null;
    final later = _later[notice.kind];
    if (later == null || later.version != notice.version) return notice;
    return _hasPassed(intervals.afterPostponing, since: later.at, now: now)
        ? notice
        : null;
  }

  /// 「あとで」を選んだ。
  void postpone(UpdateNotice notice, DateTime now) =>
      _later[notice.kind] = (version: notice.version, at: now);

  /// 端末の時計が戻って、前の時刻が先になっていたら、過ぎたとみなす
  static bool _hasPassed(
    Duration interval, {
    required DateTime? since,
    required DateTime now,
  }) =>
      since == null || since.isAfter(now) || now.difference(since) >= interval;

  static UpdateSettings? _decode(List<int> body) {
    if (body.length > maxBodySize) return null;
    try {
      return UpdateSettings.fromJson(jsonDecode(utf8.decode(body)));
    } on FormatException {
      return null;
    }
  }

  static ({AppVersion version, DateTime at}) _readLater(Object? json) {
    final later = json! as Map<String, Object?>;
    return (
      version: AppVersion.tryParse(later['version']! as String)!,
      at: _date(later['at'])!,
    );
  }

  static DateTime? _date(Object? milliseconds) => milliseconds == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(milliseconds as int);
}
