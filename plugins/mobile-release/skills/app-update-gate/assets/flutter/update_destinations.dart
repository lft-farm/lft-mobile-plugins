import 'package:flutter/foundation.dart';

import 'update_record.dart';

/// 版の設定を読む先と、読む間隔。
///
/// 下の3つは仮の値なので、配信元と、このアプリ自身の ID に替える。
abstract final class UpdateDestinations {
  static const String _feed = 'https://example.com/v1';
  static const String _appleId = 'APP_STORE_ID';
  static const String _androidPackage = 'com.example.app';

  /// 版の設定を読む先。配っていない OS では null。
  ///
  /// TestFlight と内部テストも公開用と同じビルドなので、本番の設定を読む。
  /// 開発用のビルドは、動作確認用を読む。
  static Uri? feedFor(TargetPlatform platform) {
    // 引数で切り替えない。公開用のビルドから、動作確認用の接続先と差し替えの入口を、
    // 文字列ごと消すため
    if (kReleaseMode) return productionFeedFor(platform);
    const override = String.fromEnvironment('UPDATE_FEED_URL');
    return switch (platform) {
      TargetPlatform.iOS => Uri.parse(
        override.isEmpty ? '$_feed/test/ios' : override,
      ),
      TargetPlatform.android => Uri.parse(
        override.isEmpty ? '$_feed/test/android' : override,
      ),
      _ => null,
    };
  }

  /// 公開用のビルドが読む先。テストは開発用のビルドで動くので、本番の ID を
  /// 確かめられるように分ける。
  static Uri? productionFeedFor(TargetPlatform platform) => switch (platform) {
    TargetPlatform.iOS => Uri.parse('$_feed/apple/$_appleId'),
    TargetPlatform.android => Uri.parse('$_feed/play/$_androidPackage'),
    _ => null,
  };

  /// 読む間隔。開発用のビルドでだけ、端末での確認のために短くできる。
  static UpdateIntervals get intervals {
    if (kReleaseMode) return const UpdateIntervals();
    const seconds = int.fromEnvironment('UPDATE_INTERVAL_SECONDS');
    if (seconds <= 0) return const UpdateIntervals();
    return const UpdateIntervals(
      afterSuccess: Duration(seconds: seconds),
      afterAttempt: Duration(seconds: 1),
    );
  }
}
