import 'dart:typed_data';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/pages/register_contractor_page.dart';
import 'package:buildmap/features/auth/register_contractor_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_auth_repository.dart';

Future<FakeSessionStore> _open(
  WidgetTester tester,
  FakeAuthRepository repo, {
  Future<UploadFile?> Function()? pickLogo,
}) async {
  tester.view.physicalSize = const Size(360, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final server = FakeServer()..on('GET /me', contractorMeJson);
  final api = server.client();
  final store = FakeSessionStore();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: store,
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => RegisterContractorPage(
                  controller: RegisterContractorController(repo, session),
                  phone: '0912345678',
                  pickLogo: pickLogo,
                ),
              ),
            ),
            child: const Text('Mở'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Mở'));
  await tester.pumpAndSettle();
  return store;
}

Future<void> _fill(WidgetTester tester) async {
  final inputs = find.byType(TextField);
  await tester.enterText(inputs.at(0), 'Công ty B');
  await tester.enterText(inputs.at(2), 'Nguyễn Văn A');
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('điền SĐT sẵn, gửi đủ thì vào app ngay, không chờ xác minh', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    final store = await _open(tester, repo);
    expect(find.text('Hồ sơ nhà thầu'), findsOneWidget);
    expect(find.text('Bước 2/2'), findsOneWidget);
    expect(find.text('Lĩnh vực nhận thầu'), findsOneWidget);
    expect(find.text('Chọn nhiều'), findsOneWidget);
    expect(find.text('Khu vực hoạt động'), findsOneWidget);
    expect(find.text('Địa chỉ'), findsNothing);
    expect(find.text('Số điện thoại'), findsNothing);
    expect(find.textContaining('xác minh'), findsNothing);
    await _fill(tester);
    await _tap(tester, find.text('Biệt thự'));
    await _tap(tester, find.text('Hoàn tất'));
    expect(repo.contractorInput?.company, 'Công ty B');
    expect(repo.contractorInput?.categories, ['Biệt thự']);
    expect(store.token, 'nt');
    expect(find.text('Mở'), findsOneWidget);
    expect(find.text('Thoát đăng ký nhà thầu?'), findsNothing);
  });

  testWidgets('máy chủ cũ: hiện câu báo, quay về màn đăng nhập', (
    tester,
  ) async {
    await _open(tester, FakeAuthRepository(legacyContractor: true));
    await _fill(tester);
    await _tap(tester, find.text('Hoàn tất'));
    expect(find.text('Đã gửi đăng ký'), findsOneWidget);
    expect(find.textContaining('Vua Thầu xác minh xong'), findsOneWidget);
    expect(find.text('Đã gửi hồ sơ nhà thầu.'), findsOneWidget);
    await _tap(tester, find.text('Về màn đăng nhập'));
    expect(find.text('Mở'), findsOneWidget);
  });

  testWidgets('thiếu tên công ty: báo dưới ô, không gửi', (tester) async {
    final repo = FakeAuthRepository();
    await _open(tester, repo);
    await tester.enterText(find.byType(TextField).at(2), 'Nguyễn Văn A');
    await _tap(tester, find.text('Hoàn tất'));
    expect(find.text('Nhập tên công ty.'), findsOneWidget);
    expect(find.text('Kiểm tra lại các ô báo đỏ.'), findsOneWidget);
    expect(repo.contractorInput, isNull);
  });

  testWidgets('chọn tỉnh rồi phường từ danh sách của máy chủ', (tester) async {
    await _open(tester, FakeAuthRepository());
    expect(find.text('Chọn tỉnh trước'), findsOneWidget);
    await _tap(tester, find.byType(DropdownButtonFormField<String>).first);
    await _tap(tester, find.text('Đà Nẵng').last);
    expect(find.text('Chọn phường'), findsOneWidget);
    await _tap(tester, find.byType(DropdownButtonFormField<String>).last);
    await _tap(tester, find.text('Hải Châu').last);
    expect(find.text('Hải Châu'), findsOneWidget);
  });

  testWidgets('tải tỉnh lỗi: hiện lỗi và nút tải lại', (tester) async {
    final repo = FakeAuthRepository(
      divisionError: const ApiException('Mất mạng.'),
    );
    await _open(tester, repo);
    expect(find.text('Mất mạng.'), findsOneWidget);
    repo.divisionError = null;
    await _tap(tester, find.text('Tải lại danh sách tỉnh'));
    expect(find.text('Mất mạng.'), findsNothing);
    expect(find.text('Chọn tỉnh'), findsOneWidget);
  });

  testWidgets('đã nhập mà bấm quay lại: hỏi trước khi thoát', (tester) async {
    await _open(tester, FakeAuthRepository());
    await tester.enterText(find.byType(TextField).at(0), 'Công ty B');
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.text('Thoát đăng ký nhà thầu?'), findsOneWidget);
    await _tap(tester, find.text('Thoát'));
    expect(find.text('Mở'), findsOneWidget);
  });

  testWidgets('không tràn ở 360 khi cỡ chữ 1.3', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, FakeAuthRepository());
    expect(tester.takeException(), isNull);
  });

  testWidgets('chưa nối chọn logo: không có ô logo', (tester) async {
    await _open(tester, FakeAuthRepository());
    expect(find.textContaining('Logo đóng dấu lên ảnh'), findsNothing);
  });

  testWidgets('chọn logo: hiện tên file, bỏ được', (tester) async {
    await _open(
      tester,
      FakeAuthRepository(),
      pickLogo: () async =>
          UploadFile(name: 'logo.png', bytes: Uint8List.fromList([1])),
    );
    expect(find.text('Logo đóng dấu lên ảnh · không bắt buộc'), findsOneWidget);
    expect(
      find.text('Chưa có thì app dùng tên công ty dạng chữ'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Tải lên'));
    expect(find.text('Đã chọn: logo.png'), findsOneWidget);
    await _tap(tester, find.text('Bỏ logo'));
    expect(
      find.text('Chưa có thì app dùng tên công ty dạng chữ'),
      findsOneWidget,
    );
  });
}
