import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/features/account/account_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_account_repository.dart';

Future<SessionController> _session() async {
  final api = signedInServer().client();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: FakeSessionStore(token: 'tok'),
  );
  await session.start();
  return session;
}

void main() {
  test(
    'hết phiên, không đăng nhập lại: chưa gửi, báo và giữ chữ đã gõ',
    () async {
      final repository = FakeAccountRepository();
      final controller = AccountController(
        repository,
        await _session(),
        ensureSignedIn: () async => false,
      );
      addTearDown(controller.dispose);

      final ok = await controller.saveBank(
        name: 'ACB',
        number: '123456789',
        owner: 'NGUYEN VAN A',
      );
      expect(ok, isFalse);
      expect(repository.calls, isEmpty);
      expect(controller.error, AccountController.signInAgainMessage);
      expect(controller.busy, isFalse);
    },
  );

  test('đăng nhập lại xong thì lưu tiếp', () async {
    final repository = FakeAccountRepository();
    var asked = 0;
    final controller = AccountController(
      repository,
      await _session(),
      ensureSignedIn: () async {
        asked++;
        return true;
      },
    );
    addTearDown(controller.dispose);

    final ok = await controller.saveBank(
      name: 'ACB',
      number: '123456789',
      owner: 'NGUYEN VAN A',
    );
    expect(ok, isTrue);
    expect(asked, 1);
    expect(repository.calls, ['saveBank ACB']);
  });
}
