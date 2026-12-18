import 'dart:convert';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/session/app_usage_reporter.dart';
import 'package:buildmap/core/session/app_usage_repository.dart';
import 'package:buildmap/core/storage/install_id_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _id = '3f2b8c1e-9a4d-4e7f-8b21-0c5d6e7f8a9b';

class _Harness {
  _Harness() {
    reporter = AppUsageReporter(
      repository: ApiAppUsageRepository(
        ApiClient(
          baseUrl: 'http://test',
          client: MockClient((request) async {
            if (offline) throw http.ClientException('offline');
            bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
            return http.Response('{"success":true,"data":{"ok":true}}', 200);
          }),
        ),
      ),
      store: store,
      now: () => time,
      platform: 'android',
      appVersion: '1.0.24',
      pushTokens: tokens,
    );
  }

  final store = MemoryInstallIdStore(installId: _id);
  final tokens = _Tokens();
  final bodies = <Map<String, dynamic>>[];
  DateTime time = DateTime.utc(2026, 12, 18, 8);
  bool offline = false;
  late final AppUsageReporter reporter;

  void wait(Duration d) => time = time.add(d);

  List<String> get events => [for (final b in bodies) b['event'] as String];
}

class _Tokens implements PushTokenSource {
  String? token;
  bool isBroken = false;
  int reads = 0;

  @override
  Future<String?> read() async {
    reads++;
    if (isBroken) throw Exception('firebase');
    return token;
  }
}

void main() {
  test('mở app: gửi open đúng hợp đồng', () async {
    final h = _Harness();
    await h.reporter.start();
    expect(h.bodies, [
      {
        'install_id': _id,
        'event': 'open',
        'platform': 'android',
        'app_version': '1.0.24',
      },
    ]);
  });

  test('xuống nền: gửi close kèm số giây ở màn hình', () async {
    final h = _Harness();
    await h.reporter.start();
    h.wait(const Duration(minutes: 2, seconds: 5));
    await h.reporter.pause();
    expect(h.bodies.last, {
      'install_id': _id,
      'event': 'close',
      'seconds': 125,
      'platform': 'android',
      'app_version': '1.0.24',
    });
    // Ẩn rồi xuống nền (hidden -> paused) chỉ báo một lần.
    await h.reporter.pause();
    expect(h.events, ['open', 'close']);
  });

  test(
    'quay lại nhanh (vd mở máy ảnh hệ thống): không tính lần mở mới',
    () async {
      final h = _Harness();
      await h.reporter.start();
      h.wait(const Duration(seconds: 30));
      await h.reporter.pause();
      h.wait(const Duration(minutes: 4, seconds: 59));
      await h.reporter.resume();
      h.wait(const Duration(seconds: 10));
      await h.reporter.pause();
      expect(h.events, ['open', 'close', 'close']);
      expect(h.bodies.last['seconds'], 10);
    },
  );

  test('quay lại sau 5 phút ở nền: gửi open mới', () async {
    final h = _Harness();
    await h.reporter.start();
    await h.reporter.pause();
    h.wait(const Duration(minutes: 5));
    await h.reporter.resume();
    expect(h.events, ['open', 'close', 'open']);
    // Đang ở màn hình mà nhận resume lần nữa: không gửi thêm.
    await h.reporter.resume();
    expect(h.events, ['open', 'close', 'open']);
  });

  test('gửi close lỗi: cộng dồn số giây sang lần đóng sau', () async {
    final h = _Harness();
    await h.reporter.start();
    h.offline = true;
    h.wait(const Duration(seconds: 40));
    await h.reporter.pause();
    expect(h.store.unsentSeconds, 40);
    await h.reporter.resume();
    h.wait(const Duration(seconds: 20));
    await h.reporter.pause();
    expect(h.store.unsentSeconds, 60);
    h.offline = false;
    await h.reporter.resume();
    h.wait(const Duration(seconds: 5));
    await h.reporter.pause();
    expect(h.events, ['open', 'close']);
    expect(h.bodies.last['seconds'], 65);
    expect(h.store.unsentSeconds, 0);
  });

  test('cộng dồn quá 86400 giây: mỗi lần close gửi tối đa 86400, phần dư gửi lần sau', () async {
    final h = _Harness();
    await h.reporter.start();
    h.offline = true;
    h.wait(const Duration(hours: 25));
    await h.reporter.pause();
    expect(h.store.unsentSeconds, 90000);
    h.offline = false;
    await h.reporter.resume();
    h.wait(const Duration(seconds: 10));
    await h.reporter.pause();
    expect(h.bodies.last['seconds'], 86400);
    expect(h.store.unsentSeconds, 3610);
    await h.reporter.resume();
    h.wait(const Duration(seconds: 5));
    await h.reporter.pause();
    expect(h.bodies.last['seconds'], 3615);
    expect(h.store.unsentSeconds, 0);
    expect(h.events, ['open', 'close', 'close']);
  });

  test(
    'đóng, mở liền nhau: lần gửi sau chờ lần trước, không cộng trùng',
    () async {
      final h = _Harness();
      await h.reporter.start();
      h.wait(const Duration(seconds: 7));
      final first = h.reporter.pause();
      await h.reporter.resume();
      h.wait(const Duration(seconds: 3));
      await Future.wait([first, h.reporter.pause()]);
      expect([for (final b in h.bodies.skip(1)) b['seconds']], [7, 3]);
    },
  );

  test('có mã FCM thì open gửi kèm push_token, close không đợi mã', () async {
    final h = _Harness()..tokens.token = 'fcm';
    await h.reporter.start();
    expect(h.bodies.single['push_token'], 'fcm');
    await h.reporter.pause();
    expect(h.bodies.last.containsKey('push_token'), isFalse);
    expect(h.tokens.reads, 1);
  });

  test('mã FCM đổi: lần mở sau gửi mã mới', () async {
    final h = _Harness()..tokens.token = 'cu';
    await h.reporter.start();
    await h.reporter.pause();
    h.tokens.token = 'moi';
    h.wait(const Duration(minutes: 6));
    await h.reporter.resume();
    expect(h.events, ['open', 'close', 'open']);
    expect(h.bodies.last['push_token'], 'moi');
    expect(h.tokens.reads, 2);
  });

  test(
    'nguồn mã lỗi hoặc không có mã: vẫn gửi open, không kèm push_token',
    () async {
      final broken = _Harness()..tokens.isBroken = true;
      await broken.reporter.start();
      expect(broken.events, ['open']);
      expect(broken.bodies.single.containsKey('push_token'), isFalse);

      final none = _Harness();
      await none.reporter.start();
      expect(none.events, ['open']);
      expect(none.bodies.single.containsKey('push_token'), isFalse);
    },
  );

  test('resume trước start: tính như mở app', () async {
    final h = _Harness();
    await h.reporter.resume();
    await h.reporter.start();
    expect(h.events, ['open']);
  });
}
