import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_version.dart';
import 'update_answer.dart';
import 'update_destinations.dart';
import 'update_feed.dart';
import 'update_record.dart';
import 'update_record_store.dart';

/// 版の設定を読み、今の版をどう扱うかを伝える。
///
/// 起動も操作も待たせず、読めなければ、前に読んだ設定で決める。止める機能は、始める処理
/// そのものの中で [isStopped] を見る。段階、理由、知らせが変わったときだけ通知する。
class UpdateGate extends ChangeNotifier with WidgetsBindingObserver {
  /// [version] はアプリの版で、利用者に見せるもの。読めなければ null。[reader] が null なら、
  /// 読みに行かず、いつも通常として扱う。[store] が null なら、記録を残さない。
  UpdateGate({
    required String? version,
    required UpdateReader? reader,
    required UpdateRecordStore? store,
    UpdateIntervals intervals = const UpdateIntervals(),
    DateTime Function() now = DateTime.now,
  }) : _version = version == null ? null : AppVersion.tryParse(version),
       _reader = reader,
       _store = store,
       _intervals = intervals,
       _now = now {
    final source = reader?.source ?? '';
    final saved = store?.load();
    _record = saved != null && saved.source == source
        ? saved
        : UpdateRecord(source: source);
    _notified = _view;
    if (reader != null && _version == null) {
      debugPrint('[update] アプリの版を読めないので、更新の案内も停止も効かない: $version');
    }
  }

  /// 保存済みの記録とアプリの版を読んで作る。通信はしない。
  ///
  /// `main()` で、`WidgetsFlutterBinding.ensureInitialized()` のすぐあとに呼ぶ。その前に
  /// 呼ぶと、記録も版も読めず、止められない。起動を妨げないように例外は投げず、読めなかった
  /// ことは端末のログに残す。
  static Future<UpdateGate> open() async {
    final feed = kIsWeb
        ? null
        : UpdateDestinations.feedFor(defaultTargetPlatform);
    SharedPreferences? preferences;
    String? version;
    if (feed != null) {
      // 片方を読めなくても、もう片方は使う
      try {
        preferences = await SharedPreferences.getInstance();
      } catch (e) {
        debugPrint('[update] 更新の記録を開けなかった: $e');
      }
      try {
        version = (await PackageInfo.fromPlatform()).version;
      } catch (e) {
        debugPrint('[update] アプリの版を読めなかった: $e');
      }
    }
    return UpdateGate(
      version: version,
      reader: feed == null ? null : UpdateFeed(feed),
      store: preferences == null
          ? null
          : PreferencesUpdateRecordStore(preferences),
      intervals: UpdateDestinations.intervals,
    );
  }

  /// 次に読むまでの最短の待ち。時計のずれで、間を置かずに起き続けないため
  static const Duration _minimumWait = Duration(seconds: 1);

  final AppVersion? _version;
  final UpdateReader? _reader;
  final UpdateRecordStore? _store;
  final UpdateIntervals _intervals;
  final DateTime Function() _now;

  late final UpdateRecord _record;
  late _UpdateView _notified;
  Future<void>? _reading;
  Timer? _timer;
  bool _isWatching = false;
  bool _isDisposed = false;

  /// 今の版をどう扱うか
  UpdateStage get stage => _record.stageOf(_version);

  /// 止める機能を使えないか。アプリ全体を止めているときも true
  bool get isStopped => stage.isStopped;

  /// 更新するまで、アプリ全体を使えないか
  bool get isBlocked => stage == UpdateStage.block;

  /// 今出す知らせ
  UpdateNotice? get notice =>
      _record.noticeFor(_version, now: _now(), intervals: _intervals);

  /// 更新が必要な理由。[locale] はアプリが今使っている言語で、その言語の理由がなければ null
  String? reasonFor(Locale locale) =>
      _record.settings?.reason(isJapanese: locale.languageCode == 'ja');

  _UpdateView get _view => (
    stage: stage,
    japanese: _record.settings?.reason(isJapanese: true),
    english: _record.settings?.reason(isJapanese: false),
    notice: notice,
  );

  /// 読み始める。起動したとき、前面に戻ったときと、前面に出したままの間は1時間ごとに読む。
  /// 画面を出したあとに呼ぶ。何度呼んでもよい。
  void watch() {
    if (_isWatching || _isDisposed || _reader == null) return;
    _isWatching = true;
    WidgetsBinding.instance.addObserver(this);
    // まだ状態が届いていない（null の）間は、前面とみなす
    didChangeAppLifecycleState(
      WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        // 「あとで」から7日たった知らせは、読まなくても出し直す
        _notifyIfChanged();
        _read(UpdateTrigger.opened);
        _schedule();
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _timer?.cancel();
        _timer = null;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    if (_isWatching) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 「あとで」を選んだ。
  void postpone(UpdateNotice notice) {
    _record.postpone(notice, _now());
    _save();
    _notifyIfChanged();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(_waitingTime, () {
      _read(UpdateTrigger.elapsed);
      _schedule();
    });
  }

  /// 次に読むまでの時間。端末の時計が戻っていても、1回分より長くは待たない
  Duration get _waitingTime {
    final attempt = _record.lastAttempt;
    final interval = _intervals.afterSuccess;
    if (attempt == null) return interval;
    final wait = interval - _now().difference(attempt);
    if (wait < _minimumWait) return _minimumWait;
    return wait > interval ? interval : wait;
  }

  /// 始めた読み取りは、画面や前面かどうかと切り離して、最後まで続ける。起動してすぐ、
  /// 本人確認や許可の画面が前に出ることがあるため
  void _read(UpdateTrigger trigger) {
    final reader = _reader;
    if (reader == null ||
        _reading != null ||
        !_record.shouldRead(
          trigger,
          isStopped: isStopped,
          now: _now(),
          intervals: _intervals,
        )) {
      return;
    }
    _record.startReading(_now());
    _save();
    _reading = reader.read().then(_finishReading).whenComplete(() {
      _reading = null;
    });
  }

  /// 読む時機なら1回読み、扱い終えるまで待つ。
  @visibleForTesting
  Future<void> readNow() async {
    _read(UpdateTrigger.opened);
    await _reading;
  }

  void _finishReading(UpdateAnswer answer) {
    if (_isDisposed) return;
    final outcome = _record.receive(answer, _now());
    _save();
    // 公開した版が正しい設定を読んでいるかを、端末のログで確かめるため、いつも残す。
    // `debugPrint` は公開用のビルドでも出る
    debugPrint(
      '[update] 版の設定を読んだ: ${outcome.name}（$answer）、'
      '段階 ${stage.name}、番号 ${_record.settings?.revision ?? 0}',
    );
    _notifyIfChanged();
  }

  void _save() {
    final store = _store;
    if (store != null) unawaited(store.save(_record));
  }

  void _notifyIfChanged() {
    final view = _view;
    if (_isDisposed || view == _notified) return;
    _notified = view;
    notifyListeners();
  }
}

/// 画面や機能から見える内容。
typedef _UpdateView = ({
  UpdateStage stage,
  String? japanese,
  String? english,
  UpdateNotice? notice,
});
