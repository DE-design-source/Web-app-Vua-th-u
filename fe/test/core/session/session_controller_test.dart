import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

SessionController _session(FakeServer server, FakeSessionStore store) {
  final api = server.client();
  return SessionController(
    api: api,
    repository: SessionRepository(api),
    store: store,
  );
}

const Map<String, Object?> _contractorMe = {
  'user': {
    'id': 9,
    'username': '0900000009',
    'name': 'Công ty B',
    'role': 'nhathau',
  },
  'bank': emptyBankJson,
  'todo': 0,
};

void main() {
  test('mở app: đọc vai trò lần trước', () async {
    final session = _session(
      FakeServer()..on('GET /config', configJson),
      FakeSessionStore(role: 'nhathau'),
    );
    await session.start();
    expect(session.status, SessionStatus.signedOut);
    expect(session.lastRole, UserRole.nhathau);
    expect(session.role, isNull);
  });

  test('vai trò lạ đã lưu bị bỏ qua', () async {
    final session = _session(
      FakeServer()..on('GET /config', configJson),
      FakeSessionStore(role: 'admin'),
    );
    await session.start();
    expect(session.lastRole, isNull);
  });

  test('đăng nhập nhà thầu: lộ vai trò và nhớ lại cho lần sau', () async {
    final store = FakeSessionStore();
    final session = _session(FakeServer()..on('GET /me', _contractorMe), store);
    await session.signIn('tok', '0900000009');
    expect(session.role, UserRole.nhathau);
    expect(session.lastRole, UserRole.nhathau);
    expect(store.role, 'nhathau');
  });

  test(
    'mở app khi tài khoản bị khoá (403): về chế độ khách, báo lý do',
    () async {
      final store = FakeSessionStore(token: 'tok', role: 'nhathau');
      final session = _session(
        FakeServer()
          ..on('GET /config', configJson)
          ..fail('GET /me', 403, error('Tài khoản đã bị khoá.')),
        store,
      );
      await session.start();
      expect(session.status, SessionStatus.signedOut);
      expect(session.notice, 'Tài khoản đã bị khoá.');
      expect(store.token, isNull);
      expect(session.config, isNotNull);
    },
  );

  test(
    'mở app với token hết hạn (401): vào chế độ khách, có cấu hình',
    () async {
      final store = FakeSessionStore(token: 'old');
      final session = _session(
        FakeServer()
          ..on('GET /config', configJson)
          ..fail('GET /me', 401, error('Phiên hết hạn.')),
        store,
      );
      await session.start();
      expect(session.status, SessionStatus.signedOut);
      expect(session.config, isNotNull);
      expect(session.me, isNull);
      expect(session.notice, contains('hết hạn'));
      expect(store.token, isNull);
    },
  );

  test('không tải được cấu hình: báo lỗi để thử lại, không quay mãi', () async {
    final server = FakeServer()
      ..fail('GET /config', 500, error('Máy chủ bận.'))
      ..fail('GET /me', 401, error('Phiên hết hạn.'));
    final session = _session(server, FakeSessionStore(token: 'old'));
    await session.start();
    expect(session.status, SessionStatus.failed);
    expect(session.error, 'Máy chủ bận.');
    server.on('GET /config', configJson);
    await session.start();
    expect(session.status, SessionStatus.signedOut);
    expect(session.config, isNotNull);
  });

  test('mở app có phiên hợp lệ: vào phiên', () async {
    final session = _session(
      FakeServer()
        ..on('GET /config', configJson)
        ..on('GET /me', _contractorMe),
      FakeSessionStore(token: 'tok'),
    );
    await session.start();
    expect(session.status, SessionStatus.signedIn);
    expect(session.config, isNotNull);
    expect(session.role, UserRole.nhathau);
  });
}
