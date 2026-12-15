import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/register_contractor_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_auth_repository.dart';

typedef _Setup = ({
  RegisterContractorController controller,
  FakeSessionStore store,
  SessionController session,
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
  final controller = RegisterContractorController(repo, session);
  addTearDown(controller.dispose);
  return (controller: controller, store: store, session: session);
}

RegisterContractorController _controller(FakeAuthRepository repo) =>
    _setup(repo).controller;

Future<bool> _submit(
  RegisterContractorController controller, {
  String name = 'Nguyễn Văn A',
  String phone = '0912 345 678',
  String company = 'Công ty B',
}) => controller.submit(
  name: name,
  phone: phone,
  company: company,
  street: ' 12 Lê Lợi ',
);

class _BrokenStore extends FakeSessionStore {
  @override
  Future<void> writeToken(String? value) async {
    if (value != null) throw PlatformException(code: 'keystore');
  }
}

void main() {
  test('kho bảo mật lỗi: báo lỗi, nút không quay mãi', () async {
    final api = (FakeServer()..on('GET /me', contractorMeJson)).client();
    final controller = RegisterContractorController(
      FakeAuthRepository(),
      SessionController(
        api: api,
        repository: SessionRepository(api),
        store: _BrokenStore(),
      ),
    );
    addTearDown(controller.dispose);
    expect(await _submit(controller), isFalse);
    expect(controller.busy, isFalse);
    expect(controller.error, isNotEmpty);
  });

  test('chỉ mới chọn logo: thoát vẫn phải hỏi', () {
    final controller = _controller(FakeAuthRepository());
    expect(controller.hasPicks, isFalse);
    controller.setLogo(UploadFile(name: 'logo.png', bytes: Uint8List(1)));
    expect(controller.hasPicks, isTrue);
  });

  test('thiếu họ tên, SĐT sai, thiếu tên công ty: báo dưới từng ô', () async {
    final repo = FakeAuthRepository();
    final controller = _controller(repo);
    final done = await _submit(controller, name: ' ', phone: '12', company: '');
    expect(done, isFalse);
    expect(controller.fields.keys, ['name', 'phone', 'company']);
    expect(controller.fields['company'], 'Nhập tên công ty.');
    expect(repo.calls, isEmpty);
  });

  test(
    'gửi đủ: chuẩn hoá SĐT, giữ hạng mục và địa chỉ, vào app ngay',
    () async {
      final repo = FakeAuthRepository();
      final s = _setup(repo);
      final controller = s.controller;
      await controller.loadDivisions();
      controller
        ..setProvince('Đà Nẵng')
        ..setWard('Hải Châu')
        ..toggleCategory('Nội thất')
        ..toggleCategory('Nhà phố')
        ..toggleCategory('Căn hộ')
        ..toggleCategory('Căn hộ');
      expect(await _submit(controller), isTrue);
      final input = repo.contractorInput;
      expect(input?.phone, '0912345678');
      expect(input?.categories, ['Nhà phố', 'Nội thất']);
      expect(input?.province, 'Đà Nẵng');
      expect(input?.ward, 'Hải Châu');
      expect(input?.street, '12 Lê Lợi');
      expect(controller.signedIn, isTrue);
      expect(controller.sent, isEmpty);
      expect(s.store.token, 'nt');
      expect(s.store.phone, '0912345678');
      expect(s.session.status, SessionStatus.signedIn);
    },
  );

  test('máy chủ cũ chưa cấp phiên: hiện câu báo của máy chủ', () async {
    final s = _setup(FakeAuthRepository(legacyContractor: true));
    expect(await _submit(s.controller), isTrue);
    expect(s.controller.signedIn, isFalse);
    expect(s.controller.sent, contains('Vua Thầu xác minh xong'));
    expect(s.store.token, isNull);
  });

  test('đổi tỉnh: bỏ phường đã chọn, danh sách phường theo tỉnh mới', () async {
    final controller = _controller(FakeAuthRepository());
    await controller.loadDivisions();
    expect(controller.provinceNames, ['Đà Nẵng', 'TP. Hồ Chí Minh']);
    controller
      ..setProvince('Đà Nẵng')
      ..setWard('Thanh Khê')
      ..setProvince('TP. Hồ Chí Minh');
    expect(controller.ward, '');
    expect(controller.wardNames, ['Bến Thành', 'Sài Gòn']);
  });

  test('tải tỉnh lỗi: báo lỗi, tải lại được', () async {
    final repo = FakeAuthRepository(
      divisionError: const ApiException.network(),
    );
    final controller = _controller(repo);
    await controller.loadDivisions();
    expect(controller.divisionError, isNotEmpty);
    repo.divisionError = null;
    await controller.loadDivisions();
    expect(controller.divisionError, isEmpty);
    expect(controller.divisions, fakeDivisions);
  });

  test('máy chủ báo SĐT đã có tài khoản: hiện câu báo, chưa gửi xong', () async {
    final controller = _controller(
      FakeAuthRepository(
        registerError: const ApiException(
          'Số 0912345678 đã có tài khoản. Quay lại, nhập số này để đăng nhập.',
          status: 409,
        ),
      ),
    );
    expect(await _submit(controller), isFalse);
    expect(controller.error, contains('đã có tài khoản'));
    expect(controller.sent, isEmpty);
    expect(controller.signedIn, isFalse);
    expect(controller.busy, isFalse);
  });

  test('chọn hạng mục: tính là đã nhập, bỏ chọn hết thì không', () {
    final controller = _controller(FakeAuthRepository());
    contractorCategories.forEach(controller.toggleCategory);
    expect(controller.categories, contractorCategories);
    expect(controller.hasPicks, isTrue);
    contractorCategories.forEach(controller.toggleCategory);
    expect(controller.hasPicks, isFalse);
  });

  group('logo lúc đăng ký', () {
    final logo = UploadFile(
      name: 'logo.png',
      bytes: Uint8List.fromList([1, 2, 3]),
    );

    RegisterContractorController withUpload(
      Future<void> Function(UploadFile file) upload,
    ) {
      final server = FakeServer()..on('GET /me', contractorMeJson);
      final api = server.client();
      final session = SessionController(
        api: api,
        repository: SessionRepository(api),
        store: FakeSessionStore(),
      );
      final controller = RegisterContractorController(
        FakeAuthRepository(),
        session,
        uploadLogo: upload,
      );
      addTearDown(controller.dispose);
      return controller;
    }

    test('có logo: tải lên sau khi vào phiên', () async {
      final sent = <String>[];
      final controller = withUpload((file) async => sent.add(file.name));
      controller.setLogo(logo);
      expect(controller.logo?.name, 'logo.png');
      expect(await _submit(controller), isTrue);
      expect(controller.signedIn, isTrue);
      expect(sent, ['logo.png']);
      expect(controller.logoError, isEmpty);
    });

    test('bỏ logo: không tải gì', () async {
      final sent = <String>[];
      final controller = withUpload((file) async => sent.add(file.name));
      controller
        ..setLogo(logo)
        ..clearLogo();
      expect(await _submit(controller), isTrue);
      expect(sent, isEmpty);
    });

    test('tải logo lỗi: vẫn vào app, giữ câu báo', () async {
      final controller = withUpload(
        (file) async => throw const ApiException('Ảnh logo quá lớn.'),
      );
      controller.setLogo(logo);
      expect(await _submit(controller), isTrue);
      expect(controller.signedIn, isTrue);
      expect(controller.logoError, 'Ảnh logo quá lớn.');
    });
  });
}
