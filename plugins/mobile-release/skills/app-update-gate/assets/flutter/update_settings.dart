import 'package:flutter/foundation.dart';

import 'app_version.dart';

/// 最低版より古い版を、どこまで止めるか。
enum UpdateEnforcement {
  /// 一部の機能だけを止める
  limit,

  /// アプリ全体を止める
  block,
}

/// 配信された版の設定。
///
/// 端末に残すときも、配信と同じ形で書く。読み戻すときに、同じ検査を通すため。
@immutable
class UpdateSettings {
  const UpdateSettings._({
    required this.revision,
    required this.latest,
    required this.stop,
    required ({String? ja, String? en})? message,
  }) : _message = message;

  /// 約束と違う形なら [FormatException] を投げる。
  factory UpdateSettings.fromJson(Object? json) {
    if (json is! Map<String, Object?>) throw const FormatException('応答の形');
    // 項目そのものがないことを、null と同じに扱わない
    T read<T>(String key) {
      final value = json[key];
      if (!json.containsKey(key) || value is! T) throw FormatException(key);
      return value;
    }

    if (read<int>('schema') != _schema) throw const FormatException('schema');
    final revision = read<int>('revision');
    if (revision < 0) throw const FormatException('revision');
    final latest = _version('latest', read<String?>('latest'));
    final minimum = _version('minimum', read<String?>('minimum'));
    final enforcement = read<String?>('enforcement');
    if ((minimum == null) != (enforcement == null)) {
      throw const FormatException('enforcement');
    }
    if (latest != null && minimum != null && latest < minimum) {
      throw const FormatException('latest');
    }
    return UpdateSettings._(
      revision: revision,
      latest: latest,
      stop: minimum == null
          ? null
          : (
              minimum: minimum,
              enforcement:
                  UpdateEnforcement.values.asNameMap()[enforcement] ??
                  (throw const FormatException('enforcement')),
            ),
      message: _readMessage(read<Map<String, Object?>?>('message')),
    );
  }

  static const int _schema = 1;
  static const int _maxMessageLength = 120;

  /// 変更のたびに増える番号
  final int revision;

  /// 案内版。これより古い版に、更新を案内する
  final AppVersion? latest;

  /// 最低版と強さ。これより古い版を止める
  final ({AppVersion minimum, UpdateEnforcement enforcement})? stop;

  final ({String? ja, String? en})? _message;

  /// 利用者に見せる理由。その言語の理由がなければ、別の言語で代えずに null を返す。
  String? reason({required bool isJapanese}) =>
      isJapanese ? _message?.ja : _message?.en;

  Map<String, Object?> toJson() => {
    'schema': _schema,
    'revision': revision,
    'latest': latest?.toString(),
    'minimum': stop?.minimum.toString(),
    'enforcement': stop?.enforcement.name,
    'message': switch (_message) {
      null => null,
      (:final ja, :final en) => {'ja': ja, 'en': en},
    },
  };

  static AppVersion? _version(String key, String? text) => text == null
      ? null
      : AppVersion.tryParse(text) ?? (throw FormatException(key));

  static ({String? ja, String? en})? _readMessage(Map<String, Object?>? json) {
    if (json == null) return null;
    String? read(String language) => switch (json[language]) {
      null => null,
      final String text when _isOneLine(text) => text,
      _ => throw const FormatException('message'),
    };
    final message = (ja: read('ja'), en: read('en'));
    if (message.ja == null && message.en == null) {
      throw const FormatException('message');
    }
    return message;
  }

  /// 長さは Unicode のコードポイントで数える（`length` だと絵文字が 2 になる）
  static bool _isOneLine(String text) =>
      text.runes.length <= _maxMessageLength && !text.runes.any(_isBreak);

  /// 制御文字（Cc）と、行・段落の区切り
  static bool _isBreak(int rune) =>
      rune < 0x20 ||
      (rune >= 0x7f && rune < 0xa0) ||
      rune == 0x2028 ||
      rune == 0x2029;
}
