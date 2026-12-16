import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_auth_repository.dart';

Map<String, Object?> _me({required bool appraiser}) => {
  ...meJson,
  'user': {...meJson['user']! as Map<String, Object?>, 'appraiser': appraiser},
};

({AuthController auth, SessionController session, FakeSessionStore store})
_setup(FakeAuthRepository repo, {bool appraiser = true}) {
  final api = (FakeServer()..on('GET /me', _me(appraiser: appraiser))).client();
  final store = FakeSessionStore();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: store,
  );
  final auth = AuthController(repo, session, role: UserRole.appraiser);
  addTearDown(auth.dispose);
  return (auth: auth, session: session, store: store);
}

void main() {
  test('ô Thẩm định: gửi as=thamdinh, vào app, nhớ ô Thẩm định', () async {
    final repo = FakeAuthRepository(
      replies: {UserRole.appraiser: signedInReply},
    );
    final s = _setup(repo);

    final outcome = await s.auth.submitPhone('0900000001');
    expect(outcome, isA<PhoneSignedIn>());
    expect(repo.calls, ['phone 0900000001 thamdinh']);
    expect(s.session.me?.user.canAppraise, isTrue);
    expect(s.session.lastRole, UserRole.appraiser);
    expect(s.store.role, 'thamdinh');
  });

  test(
    'CTV chưa bật quyền (409): hiện câu máy chủ, không tự vào bằng CTV',
    () async {
      const message =
          'Số 0900000001 chưa được bật quyền thẩm định. Liên hệ admin Vua Thầu '
          'hoặc chọn "Cộng tác viên" để đăng nhập.';
      final repo = FakeAuthRepository(
        replies: {UserRole.ctv: signedInReply},
        errors: {UserRole.appraiser: const ApiException(message, status: 409)},
      );
      final s = _setup(repo);

      final outcome = await s.auth.submitPhone('0900000001');
      expect(outcome, isA<PhoneFailed>());
      expect(s.auth.error, message);
      expect(s.auth.switchTo, isNull);
      expect(repo.calls, ['phone 0900000001 thamdinh']);
      expect(s.session.status, isNot(SessionStatus.signedIn));
    },
  );

  test('số chưa có tài khoản (404): hiện câu máy chủ', () async {
    final repo = FakeAuthRepository(
      errors: {
        UserRole.appraiser: const ApiException(
          'Số này chưa có tài khoản thẩm định. Liên hệ admin Vua Thầu.',
          status: 404,
        ),
      },
    );
    final s = _setup(repo);

    expect(await s.auth.submitPhone('0900000001'), isA<PhoneFailed>());
    expect(s.auth.error, AuthController.appraiserNotRegistered);
  });

  test(
    'máy chủ trả registered=false: không sang đăng ký, báo chưa có tài khoản',
    () async {
      final s = _setup(FakeAuthRepository());

      expect(await s.auth.submitPhone('0900000001'), isA<PhoneFailed>());
      expect(s.auth.error, AuthController.appraiserNotRegistered);
      expect(s.auth.failure, AuthController.appraiserNotRegistered);
    },
  );

  test('số nhà thầu (409): không tự đổi vai trò', () async {
    final repo = FakeAuthRepository(
      errors: {UserRole.appraiser: wrongRole('Nhà thầu')},
    );
    final s = _setup(repo);

    expect(await s.auth.submitPhone('0900000001'), isA<PhoneFailed>());
    expect(s.auth.error, contains('"Nhà thầu"'));
    expect(repo.calls, hasLength(1));
  });

  test('ô Cộng tác viên với CTV có cờ: nhớ ô Cộng tác viên', () async {
    final repo = FakeAuthRepository(replies: {UserRole.ctv: signedInReply});
    final s = _setup(repo);
    s.auth.pickRole(UserRole.ctv);

    await s.auth.submitPhone('0900000001');
    expect(s.session.me?.user.canAppraise, isTrue);
    expect(s.store.role, 'ctv');
  });
}
