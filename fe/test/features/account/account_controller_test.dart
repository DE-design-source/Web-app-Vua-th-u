import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/features/account/account_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_account_repository.dart';

void main() {
  test('xoá tài khoản: báo câu của máy chủ, quên SĐT và vai trò', () async {
    final api = (signedInServer()..on('GET /me', meJson)).client();
    final store = FakeSessionStore(
      token: 'tok',
      phone: '0912345678',
      role: 'ctv',
    );
    final session = SessionController(
      api: api,
      repository: SessionRepository(api),
      store: store,
    );
    await session.start();
    expect(session.lastPhone, '0912345678');
    final repository = FakeAccountRepository()
      ..deleteMessage = 'Đã xoá tài khoản. Cảm ơn bạn.';
    final controller = AccountController(repository, session);
    addTearDown(controller.dispose);

    expect(await controller.deleteAccount(), isTrue);
    expect(session.status, SessionStatus.signedOut);
    expect(session.notice, 'Đã xoá tài khoản. Cảm ơn bạn.');
    expect(session.lastPhone, isEmpty);
    expect(session.lastRole, isNull);
    expect(store.token, isNull);
    expect(store.phone, isEmpty);
    expect(store.role, isEmpty);
  });

  test('máy chủ không gửi câu báo: dùng câu mặc định', () async {
    final api = (signedInServer()..on('GET /me', meJson)).client();
    final session = SessionController(
      api: api,
      repository: SessionRepository(api),
      store: FakeSessionStore(token: 'tok'),
    );
    await session.start();
    final repository = FakeAccountRepository()..deleteMessage = '';
    final controller = AccountController(repository, session);
    addTearDown(controller.dispose);

    expect(await controller.deleteAccount(), isTrue);
    expect(session.notice, SessionController.deletedNotice);
  });
}
