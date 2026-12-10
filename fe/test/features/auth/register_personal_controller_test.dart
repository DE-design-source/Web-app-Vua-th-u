import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/auth/register_personal_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_auth_repository.dart';

typedef _Setup = ({
  RegisterPersonalController controller,
  FakeSessionStore store,
});

_Setup _setup(FakeAuthRepository repo) {
  final server = FakeServer()..on('GET /me', contractorMeJson);
  final api = server.client();
  final store = FakeSessionStore();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: store,
  );
  final controller = RegisterPersonalController(repo, session, '0912345678');
  addTearDown(controller.dispose);
  return (controller: controller, store: store);
}

void main() {
  test('Bắt đầu dùng: gửi họ tên, việc cần, khu vực; vào phiên ngay', () async {
    final repo = FakeAuthRepository();
    final (:controller, :store) = _setup(repo);
    await controller.loadDivisions();
    controller
      ..toggleNeed('Theo dõi công trình')
      ..toggleNeed('Chụp ảnh công trình')
      ..setProvince('TP. Hồ Chí Minh');
    expect(await controller.submit(name: ' Nguyễn Văn A '), isTrue);
    final input = repo.contractorInput;
    expect(input?.toJson(), {
      'name': 'Nguyễn Văn A',
      'phone': '0912345678',
      'company': '',
      'categories': <String>[],
      'province': 'TP. Hồ Chí Minh',
      'ward': '',
      'street': '',
      'kind': 'ca_nhan',
      'needs': ['Chụp ảnh công trình', 'Theo dõi công trình'],
    });
    expect(controller.signedIn, isTrue);
    expect(store.token, 'nt');
  });

  test('Để sau: tạo tài khoản không kèm thông tin', () async {
    final repo = FakeAuthRepository();
    final (:controller, store: _) = _setup(repo);
    controller
      ..toggleNeed('Báo cáo khách hàng')
      ..setProvince('Đà Nẵng');
    expect(await controller.submit(name: 'A', later: true), isTrue);
    final input = repo.contractorInput;
    expect(input?.name, '');
    expect(input?.province, '');
    expect(input?.needs, isEmpty);
    expect(input?.toJson()['kind'], 'ca_nhan');
  });

  test('Bắt đầu dùng khi tên trống: báo dưới ô, không gửi', () async {
    final repo = FakeAuthRepository();
    final (:controller, store: _) = _setup(repo);
    expect(await controller.submit(name: '   '), isFalse);
    expect(controller.fields['name'], 'Nhập họ tên.');
    expect(repo.contractorInput, isNull);
    // Để sau vẫn cho tên trống.
    expect(await controller.submit(name: '', later: true), isTrue);
    expect(controller.fields, isEmpty);
  });

  test(
    'máy chủ chưa cấp phiên: câu báo là thông tin, không phải lỗi',
    () async {
      final repo = FakeAuthRepository(legacyContractor: true);
      final (:controller, store: _) = _setup(repo);
      expect(await controller.submit(name: 'A'), isFalse);
      expect(controller.error, isEmpty);
      expect(controller.notice, startsWith('Đã gửi đăng ký nhà thầu'));
    },
  );

  test('bấm lại một việc thì bỏ chọn', () {
    final (:controller, store: _) = _setup(FakeAuthRepository());
    controller
      ..toggleNeed('Theo dõi công trình')
      ..toggleNeed('Theo dõi công trình');
    expect(controller.needs, isEmpty);
  });

  test('máy chủ báo lỗi: giữ câu báo, chưa vào phiên', () async {
    final repo = FakeAuthRepository(
      registerError: const ApiException('Số này đã có tài khoản', status: 409),
    );
    final (:controller, :store) = _setup(repo);
    expect(await controller.submit(name: 'A'), isFalse);
    expect(controller.error, 'Số này đã có tài khoản');
    expect(controller.signedIn, isFalse);
    expect(store.token, isNull);
  });

  test('mạng rớt / 409 nhưng tài khoản đã tạo: vào luôn bằng SĐT', () async {
    for (final failure in const [
      ApiException('Số này đã có tài khoản', status: 409),
      ApiException.timeout(),
    ]) {
      final repo = FakeAuthRepository(
        registerError: failure,
        replies: {UserRole.nhathau: signedInReply},
      );
      final (:controller, :store) = _setup(repo);
      expect(await controller.submit(name: 'A'), isTrue);
      expect(controller.error, isEmpty);
      expect(store.token, 'tok');
      expect(repo.calls.last, 'phone 0912345678 nhathau');
    }
  });
}
