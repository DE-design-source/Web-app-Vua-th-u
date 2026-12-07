import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/auth_model.dart';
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
}) {
  final server = FakeServer()..on('GET /me', me);
  final api = server.client();
  final store = FakeSessionStore();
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

void main() {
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

  test('chọn nhầm vai trò (409): gợi ý chuyển sang Nhà thầu', () async {
    final s = _setup(
      FakeAuthRepository(errors: {UserRole.ctv: wrongRole('Nhà thầu')}),
    );
    final outcome = await s.auth.submitPhone('0900000001', UserRole.ctv);
    expect(
      outcome,
      isA<PhoneWrongRole>().having(
        (o) => o.suggested,
        'suggested',
        UserRole.nhathau,
      ),
    );
    expect(s.auth.switchTo, UserRole.nhathau);
    expect(s.auth.error, contains('"Nhà thầu"'));
  });

  test('chọn nhầm vai trò Nhà thầu: gợi ý Cộng tác viên', () async {
    final s = _setup(
      FakeAuthRepository(
        errors: {UserRole.nhathau: wrongRole('Cộng tác viên')},
      ),
    );
    await s.auth.submitPhone('0900000001', UserRole.nhathau);
    expect(s.auth.switchTo, UserRole.ctv);
  });

  test('SĐT sai: báo dưới ô, không gọi máy chủ', () async {
    final s = _setup(FakeAuthRepository());
    final outcome = await s.auth.submitPhone('123', UserRole.ctv);
    expect(outcome, isA<PhoneFailed>());
    expect(s.auth.fields['phone'], contains('Số điện thoại chưa đúng'));
    expect(s.repo.calls, isEmpty);
  });

  test('đổi vai trò xoá câu báo cũ', () async {
    final s = _setup(
      FakeAuthRepository(errors: {UserRole.ctv: wrongRole('Nhà thầu')}),
      role: UserRole.ctv,
    );
    expect(s.auth.role, UserRole.ctv);
    await s.auth.submitPhone('0900000001', UserRole.ctv);
    s.auth.pickRole(UserRole.nhathau);
    expect(s.auth.role, UserRole.nhathau);
    expect(s.auth.switchTo, isNull);
    expect(s.auth.error, isEmpty);
  });
}
