import 'package:flutter/foundation.dart';

/// 版の設定を読みに行った答え。
@immutable
sealed class UpdateAnswer {
  const UpdateAnswer();
}

/// 配信から届いた応答。
class UpdateResponse extends UpdateAnswer {
  const UpdateResponse(this.status, this.body);

  final int status;
  final List<int> body;

  @override
  String toString() => '$status、${body.length} バイト';
}

/// 応答が届かなかった。
class UpdateFailure extends UpdateAnswer {
  const UpdateFailure(this.reason);

  /// 例外の型などの短い名前。端末のログに残す
  final String reason;

  @override
  String toString() => '応答なし: $reason';
}

/// 答えをどう扱ったか。
enum UpdateOutcome {
  adopted,

  /// 保存済みのものより古い。配信の反映が遅れると、変えた直後に前の設定が届くことがある
  older,

  /// 配信に設定がない（404）。保存済みの設定があれば、そのまま使う
  noSettings,
  malformed,
  failed,
}

/// 版の設定を読みに行くもの。
abstract interface class UpdateReader {
  /// 読みに行く先。違う先から読んだ記録を、取り違えないために使う
  String get source;

  /// 例外は投げない
  Future<UpdateAnswer> read();
}
