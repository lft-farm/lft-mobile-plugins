import 'package:flutter/foundation.dart';

/// 利用者に見せるアプリの版。
///
/// 足りない数字は 0 とみなすので、`1.18` と `1.18.0` は同じ。
@immutable
class AppVersion implements Comparable<AppVersion> {
  const AppVersion._(this._numbers);

  final List<int> _numbers;

  static const int _maxCount = 3;

  /// 半角の数字 1〜9 桁を 1〜3 個、ドットでつないだもの
  static final RegExp _pattern = RegExp(r'^[0-9]{1,9}(\.[0-9]{1,9}){0,2}$');

  /// 読めなければ null。`-beta` などが付いたものは、比べ方が決まらないので読まない。
  static AppVersion? tryParse(String text) {
    if (!_pattern.hasMatch(text)) return null;
    final numbers = [for (final part in text.split('.')) int.parse(part)];
    return AppVersion._([
      ...numbers,
      for (var i = numbers.length; i < _maxCount; i++) 0,
    ]);
  }

  @override
  int compareTo(AppVersion other) {
    for (var i = 0; i < _maxCount; i++) {
      final order = _numbers[i].compareTo(other._numbers[i]);
      if (order != 0) return order;
    }
    return 0;
  }

  bool operator <(AppVersion other) => compareTo(other) < 0;

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hashAll(_numbers);

  @override
  String toString() => _numbers.join('.');
}
