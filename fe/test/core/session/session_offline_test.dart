import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/storage/session_cache_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

SessionController _session(
  FakeServer server,
  SessionCacheStore cache, {
  String? token = 'tok',
  List<int>? left,
}) {
  final api = server.client();
  return SessionController(
    api: api,
    repository: SessionRepository(api, cache: cache),
    store: FakeSessionStore(token: token),
    onLeave: (id) async => left?.add(id),
  );
}

/// Máy chủ không tới được: mọi lời gọi lỗi 503 như mạng chập chờn.
FakeServer _offline() => FakeServer()
  ..fail('GET /config', 503, error('Máy chủ bận.'))
  ..fail('GET /me', 503, error('Máy chủ bận.'));

void main() {
  test(
    'mở app mất mạng, đã nhớ cấu hình và người dùng: vào app, báo ngoại tuyến',
    () async {
      final cache = MemorySessionCacheStore();
      await _session(signedInServer(), cache).start();

      final session = _session(_offline(), cache);
      await session.start();
      expect(session.status, SessionStatus.signedIn);
      expect(session.offline, isTrue);
      expect(session.me?.user.id, 7);
      expect(session.config?.maxPhotos, 20);
      expect(SessionController.offlineNotice, startsWith('Đang ngoại tuyến'));
    },
  );

  test('bản nhớ trên máy chỉ giữ 4 số cuối tài khoản ngân hàng', () async {
    final cache = MemorySessionCacheStore();
    final server = FakeServer()
      ..on('GET /config', configJson)
      ..on('GET /me', {
        ...meJson,
        'bank': {'name': 'Vietcombank', 'no': '0123456789', 'owner': 'A'},
      });
    await _session(server, cache).start();
    final saved = await cache.read('me');
    expect((saved?['bank'] as Map)['no'], '6789');
    final session = _session(_offline(), cache);
    await session.start();
    expect(session.me?.bank?.number, '6789');
  });

  test('mất mạng mà chưa có bản nhớ: vẫn màn lỗi "Thử lại"', () async {
    final session = _session(_offline(), MemorySessionCacheStore());
    await session.start();
    expect(session.status, SessionStatus.failed);
    expect(session.offline, isFalse);
  });

  test('mất mạng, chưa đăng nhập (không có token): màn lỗi như cũ', () async {
    final cache = MemorySessionCacheStore();
    await _session(signedInServer(), cache).start();
    final session = _session(_offline(), cache, token: null);
    await session.start();
    expect(session.status, SessionStatus.failed);
  });

  test(
    'token hết hạn (401) thì không dùng bản nhớ: vào chế độ khách',
    () async {
      final cache = MemorySessionCacheStore();
      await _session(signedInServer(), cache).start();
      final server = FakeServer()
        ..on('GET /config', configJson)
        ..fail('GET /me', 401, error('Hết phiên.'));
      final session = _session(server, cache);
      await session.start();
      expect(session.status, SessionStatus.signedOut);
      expect(session.offline, isFalse);
    },
  );

  test('đăng xuất thì quên người dùng đã nhớ', () async {
    final cache = MemorySessionCacheStore();
    final session = _session(signedInServer(), cache);
    await session.start();
    await session.signOut();
    expect(await cache.read('me'), isNull);
  });

  test(
    'tự đăng xuất báo dọn dữ liệu của người đó; hết phiên thì không',
    () async {
      final left = <int>[];
      final session = _session(
        signedInServer(),
        MemorySessionCacheStore(),
        left: left,
      );
      await session.start();
      await session.signOut(expired: true);
      expect(left, isEmpty);

      await session.signIn('tok2', '0900000001');
      await session.signOut();
      expect(left, [7]);
    },
  );
}
