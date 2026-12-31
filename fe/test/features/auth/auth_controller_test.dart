import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_auth_repository.dart';

typedef _Setup = ({
  AuthController auth,
  FakeAuthRepository repo,
  FakeSessionStore store,
});

_Setup _setup(
  FakeAuthRepository repo, {
  Map<String, Object?> me = meJson,
  UserRole? role,
  FakeSessionStore? store,
}) {
  final server = FakeServer()..on('GET /me', me);
  final api = server.client();
  store ??= FakeSessionStore();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: store,
  );
  return (
    auth: AuthController(repo, session, role: role),
    repo: repo,
    store: store,
  );
}

/// Kho bảo mật trên máy lỗi khi lưu token.
class _BrokenStore extends FakeSessionStore {
  @override
  Future<void> writeToken(String? value) async =>
      throw PlatformException(code: 'keystore');
}

void main() {
  test('kho bảo mật lỗi khi lưu phiên: hết quay, báo lỗi dễ hiểu', () async {
    final s = _setup(
      FakeAuthRepository(replies: {UserRole.ctv: signedInReply}),
      store: _BrokenStore(),
    );
    final outcome = await s.auth.submitPhone('0900000001');
    expect(outcome, isA<PhoneFailed>());
    expect(s.auth.busy, isFalse);
    expect(s.auth.error, contains('Không lưu được phiên đăng nhập'));
  });

  test(
    'nhà thầu đang xác minh lại (403): hiện ghi chú chờ, không báo lỗi',
    () async {
      final s = _setup(
        FakeAuthRepository(
          errors: {
            UserRole.nhathau: const ApiException(
              'Vua Thầu đang xác minh lại hồ sơ nhà thầu của bạn. Xác minh '
              'xong, nhập lại số này để vào.',
              status: 403,
            ),
          },
        ),
      );
      final outcome = await s.auth.submitPhone('0900000001', UserRole.nhathau);
      expect(outcome, isA<PhoneNotRegistered>());
      expect(s.auth.contractorNote?.ntPending, isTrue);
      expect(s.auth.error, isEmpty);
    },
  );

  test('403 khác (tài khoản khoá) vẫn báo lỗi', () async {
    final s = _setup(
      FakeAuthRepository(
        errors: {
          UserRole.ctv: const ApiException(
            'Tài khoản đã bị khoá.',
            status: 403,
          ),
        },
      ),
    );
    expect(await s.auth.submitPhone('0900000001'), isA<PhoneFailed>());
    expect(s.auth.error, 'Tài khoản đã bị khoá.');
    expect(s.auth.contractorNote, isNull);
  });

  test('SĐT đã có tài khoản: vào app, gửi đúng vai trò, nhớ vai trò', () async {
    final s = _setup(
      FakeAuthRepository(replies: {UserRole.nhathau: signedInReply}),
      me: contractorMeJson,
    );
    final outcome = await s.auth.submitPhone('0900 000 001', UserRole.nhathau);
    expect(outcome, isA<PhoneSignedIn>());
    expect(s.repo.calls, ['phone 0900000001 nhathau']);
    expect(s.store.token, 'tok');
    expect(s.store.role, 'nhathau');
    expect(s.auth.busy, isFalse);
  });

  test(
    'CTV chưa có tài khoản: trả SĐT để sang đăng ký, không hiện ghi chú',
    () async {
      final s = _setup(FakeAuthRepository());
      final outcome = await s.auth.submitPhone('0912345678', UserRole.ctv);
      expect(
        outcome,
        isA<PhoneNotRegistered>().having((o) => o.phone, 'phone', '0912345678'),
      );
      expect(s.auth.contractorNote, isNull);
    },
  );

  test('nhà thầu đang chờ xác minh: hiện ghi chú chờ', () async {
    final s = _setup(
      FakeAuthRepository(
        replies: {
          UserRole.nhathau: const PhoneResultModel(
            phone: '0912345678',
            session: null,
            ntPending: true,
          ),
        },
      ),
    );
    final outcome = await s.auth.submitPhone('0912345678', UserRole.nhathau);
    expect(outcome, isA<PhoneNotRegistered>());
    expect(s.auth.contractorNote?.ntPending, isTrue);
    s.auth.clearNotes();
    expect(s.auth.contractorNote, isNull);
  });

  test('ô Cộng tác viên, số của nhà thầu (409): chỉ báo nhầm ô, không tự vào Nhà thầu', () async {
    final s = _setup(
      FakeAuthRepository(
        errors: {UserRole.ctv: wrongRole('Nhà thầu')},
        replies: {UserRole.nhathau: signedInReply},
      ),
      me: contractorMeJson,
    );
    final outcome = await s.auth.submitPhone('0900000001');
    expect(outcome, isA<PhoneWrongRole>());
    expect(s.repo.calls, ['phone 0900000001 ctv']);
    expect(s.store.role, isNot('nhathau'));
    expect(s.auth.error, contains('là tài khoản Nhà thầu'));
  });

  test(
    'ô Nhà thầu, số này của CTV: chỉ báo nhầm ô, không tự vào CTV',
    () async {
      final s = _setup(
        FakeAuthRepository(
          errors: {UserRole.nhathau: wrongRole('Cộng tác viên')},
          replies: {UserRole.ctv: signedInReply},
        ),
        role: UserRole.nhathau,
      );
      final outcome = await s.auth.submitPhone('0900000001');
      expect(outcome, isA<PhoneWrongRole>());
      expect(s.repo.calls, ['phone 0900000001 nhathau']);
      expect(s.auth.error, contains('là tài khoản Cộng tác viên'));
    },
  );

  test('SĐT sai: báo dưới ô, không gọi máy chủ', () async {
    final s = _setup(FakeAuthRepository());
    final outcome = await s.auth.submitPhone('123', UserRole.ctv);
    expect(outcome, isA<PhoneFailed>());
    expect(s.auth.fields['phone'], contains('Số điện thoại chưa đúng'));
    expect(s.repo.calls, isEmpty);
  });

  test('đổi vai trò xoá câu báo cũ', () async {
    final s = _setup(
      FakeAuthRepository(
        errors: {UserRole.ctv: const ApiException('Lỗi', status: 400)},
      ),
      role: UserRole.ctv,
    );
    expect(s.auth.role, UserRole.ctv);
    await s.auth.submitPhone('0900000001', UserRole.ctv);
    expect(s.auth.error, 'Lỗi');
    s.auth.pickRole(UserRole.nhathau);
    expect(s.auth.role, UserRole.nhathau);
    expect(s.auth.error, isEmpty);
  });
}
