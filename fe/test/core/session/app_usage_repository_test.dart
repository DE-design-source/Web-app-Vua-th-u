import 'dart:convert';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/session/app_usage_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _id = '3f2b8c1e-9a4d-4e7f-8b21-0c5d6e7f8a9b';

void main() {
  test('open: đúng đường dẫn, không gửi seconds, có token thì gắn', () async {
    late http.Request sent;
    final api = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((request) async {
        sent = request;
        return http.Response('{"success":true,"data":{"ok":true}}', 200);
      }),
    )..token = 'tok';
    final ok = await ApiAppUsageRepository(api).send(
      const AppUsageEvent(
        installId: _id,
        kind: AppUsageKind.open,
        platform: 'android',
        appVersion: '1.0.24',
      ),
    );
    expect(ok, isTrue);
    expect(sent.method, 'POST');
    expect(sent.url.path, '/api/v1/public/app-usage');
    expect(sent.headers['Authorization'], 'Bearer tok');
    expect(jsonDecode(sent.body), {
      'install_id': _id,
      'event': 'open',
      'platform': 'android',
      'app_version': '1.0.24',
    });
  });

  test('close: gửi seconds; push_token trống thì không gửi', () {
    const event = AppUsageEvent(
      installId: _id,
      kind: AppUsageKind.close,
      seconds: 90,
      platform: 'ios',
      appVersion: '1.0.24',
      osVersion: '17.2',
      pushToken: '',
    );
    expect(event.toJson(), {
      'install_id': _id,
      'event': 'close',
      'seconds': 90,
      'platform': 'ios',
      'app_version': '1.0.24',
      'os_version': '17.2',
    });
  });

  test('có mã FCM thì gửi push_token', () {
    const event = AppUsageEvent(
      installId: _id,
      kind: AppUsageKind.open,
      appVersion: '1.0.24',
      pushToken: 'fcm',
    );
    expect(event.toJson()['push_token'], 'fcm');
    expect(event.toJson().containsKey('platform'), isFalse);
  });

  test('máy chủ lỗi hoặc mất mạng: trả false, không ném lỗi', () async {
    final failing = ApiClient(
      baseUrl: 'http://test',
      client: MockClient(
        (_) async =>
            http.Response('{"success":false,"error":"Quá nhanh"}', 429),
      ),
    );
    final offline = ApiClient(
      baseUrl: 'http://test',
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    const event = AppUsageEvent(
      installId: _id,
      kind: AppUsageKind.open,
      appVersion: '1.0.24',
    );
    expect(await ApiAppUsageRepository(failing).send(event), isFalse);
    expect(await ApiAppUsageRepository(offline).send(event), isFalse);
  });
}
