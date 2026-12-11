import 'dart:convert';

import 'package:buildmap/core/network/api_exception.dart';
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
    },
  );

  test('chuyển vai trò: đổi token, vai trò mới, không đăng xuất', () async {
    final store = FakeSessionStore();
    final server = FakeServer()..on('GET /me', _contractorMe);
    final session = _session(server, store);
    await session.signIn('tok', '0900000009');
    server
      ..routes['POST /auth/switch-role'] = (request) {
        expect(jsonDecode(request.body), {'role': 'ctv'});
        return (
          200,
          ok({
            'access_token': 'tok2',
            'message': 'Đã chuyển sang Cộng tác viên.',
          }),
        );
      }
      ..on('GET /me', {
        ..._contractorMe,
        'user': {
          'id': 9,
          'username': '0900000009',
          'name': 'Công ty B',
          'role': 'ctv',
        },
      });
    final message = await session.switchRole(UserRole.ctv);
    expect(message, 'Đã chuyển sang Cộng tác viên.');
    expect(session.status, SessionStatus.signedIn);
    expect(session.role, UserRole.ctv);
    expect(store.token, 'tok2');
    expect(store.role, 'ctv');
  });

  test('chuyển vai trò bị từ chối (409): giữ phiên và vai trò cũ', () async {
    final store = FakeSessionStore();
    final server = FakeServer()
      ..on('GET /me', _contractorMe)
      ..fail(
        'POST /auth/switch-role',
        409,
        error('Còn hồ sơ CTV chưa xong, chưa chuyển được.'),
      );
    final session = _session(server, store);
    await session.signIn('tok', '0900000009');
    await expectLater(
      session.switchRole(UserRole.ctv),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Còn hồ sơ CTV chưa xong, chưa chuyển được.',
        ),
      ),
    );
    expect(session.role, UserRole.nhathau);
    expect(store.token, 'tok');
  });
}
