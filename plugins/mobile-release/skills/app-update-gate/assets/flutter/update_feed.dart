import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'update_answer.dart';
import 'update_record.dart';

/// 版の設定を、公開配信から読む。利用者や端末を見分ける値は送らない。
class UpdateFeed implements UpdateReader {
  UpdateFeed(this._url, {http.Client Function()? newClient})
    : _newClient = newClient ?? http.Client.new;

  /// 始めてから読み終わるまでの合計。少しずつ届き続けるときも、ここで打ち切る
  static const Duration timeout = Duration(seconds: 10);

  final Uri _url;
  final http.Client Function() _newClient;

  @override
  String get source => _url.toString();

  @override
  Future<UpdateAnswer> read() async {
    http.Client? client;
    try {
      client = _newClient();
      return await _read(client).timeout(timeout);
    } catch (e) {
      return UpdateFailure('${e.runtimeType}');
    } finally {
      // 時間切れのときに、受け取り続けない
      client?.close();
    }
  }

  Future<UpdateAnswer> _read(http.Client client) async {
    final response = await client.send(http.Request('GET', _url));
    final body = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      body.add(chunk);
      // 長すぎると分かったら、残りを受け取らない
      if (body.length > UpdateRecord.maxBodySize) break;
    }
    return UpdateResponse(response.statusCode, body.takeBytes());
  }
}
