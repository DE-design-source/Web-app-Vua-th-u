import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/utils/json_reader.dart';
import 'package:flutter/foundation.dart';

abstract interface class FeedbackRepository {
  Future<bool> shouldAsk();
  Future<void> send({required int stars, required String comment});
  Future<void> later();
}

class ApiFeedbackRepository implements FeedbackRepository {
  const ApiFeedbackRepository(this._api);

  final ApiClient _api;

  static String get _platform => kIsWeb ? 'web' : defaultTargetPlatform.name;

  @override
  Future<bool> shouldAsk() async =>
      (await _api.get('/feedback/ask')).map.flag('ask');

  @override
  Future<void> send({required int stars, required String comment}) =>
      _api.post('/feedback', {
        'stars': stars,
        'comment': comment,
        'later': false,
        'version': Env.appVersion,
        'platform': _platform,
      });

  @override
  Future<void> later() => _api.post('/feedback', {
    'later': true,
    'version': Env.appVersion,
    'platform': _platform,
  });
}
