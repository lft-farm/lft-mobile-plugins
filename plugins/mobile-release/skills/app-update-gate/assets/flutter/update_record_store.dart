import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'update_record.dart';

/// 更新の記録の置き場。
abstract interface class UpdateRecordStore {
  /// まだないか、壊れていれば null
  UpdateRecord? load();

  /// 例外は投げない。書けなくても、次に開いたときに読み直せばよいため、失敗は端末のログに残すだけにする
  Future<void> save(UpdateRecord record);
}

/// 更新の記録を、アプリの設定に置く。
class PreferencesUpdateRecordStore implements UpdateRecordStore {
  const PreferencesUpdateRecordStore(this._preferences);

  static const String key = 'app_update_record';

  final SharedPreferences _preferences;

  @override
  UpdateRecord? load() {
    try {
      final text = _preferences.getString(key);
      if (text == null) return null;
      return UpdateRecord.fromJson(jsonDecode(text) as Map<String, Object?>);
      // 壊れ方によって、Error（型の不一致など）にも Exception にもなる
    } catch (e) {
      debugPrint('[update] 更新の記録が壊れているので、読み直す: $e');
      return null;
    }
  }

  @override
  Future<void> save(UpdateRecord record) async {
    try {
      // Android は、書けなくても例外を投げずに false を返す
      if (await _preferences.setString(key, jsonEncode(record.toJson()))) {
        return;
      }
      debugPrint('[update] 更新の記録を書けなかった');
    } catch (e) {
      debugPrint('[update] 更新の記録を書けなかった: $e');
    }
  }
}
