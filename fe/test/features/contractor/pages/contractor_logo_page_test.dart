import 'dart:async';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_logo_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import 'home_harness.dart';

Future<FakeContractorRepository> _open(
  WidgetTester tester, {
  FakeContractorRepository? repo,
  UploadFile? picked,
  LogoPicker? pick,
}) async {
  final r = repo ?? FakeContractorRepository();
  await pumpHomePage(
    tester,
    Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ContractorLogoPage(
                  repo: r,
                  pick: pick ?? () async => picked,
                ),
              ),
            ),
            child: const Text('Mở'),
          ),
        ),
      ),
    ),
    pushed: [],
  );
  await tester.tap(find.text('Mở'));
  await tester.pumpAndSettle();
  return r;
}

void main() {
  testWidgets('xem trước tên thương hiệu, cỡ Vừa và nhãn xác minh', (
    tester,
  ) async {
    await _open(tester);

    expect(find.text('Logo trên ảnh'), findsOneWidget);
    expect(find.text('Xem trước'), findsOneWidget);
    expect(find.text('Hùng Phát'), findsWidgets);
    expect(find.text('Vua Thầu xác minh'), findsOneWidget);
    expect(find.text('Mặc định: tên công ty dạng chữ'), findsOneWidget);
    expect(find.text('Tải logo công ty lên'), findsOneWidget);
    expect(find.text('Hoặc'), findsOneWidget);
    expect(find.text('Kích thước'), findsOneWidget);
    expect(find.text('Vừa'), findsWidgets);
    expect(find.text('Lưu thay đổi'), findsOneWidget);
  });

  testWidgets('chọn ảnh thì tải logo lên', (tester) async {
    final repo = await _open(
      tester,
      picked: UploadFile(name: 'logo.png', bytes: Uint8List(0)),
    );

    await tester.tap(find.text('Tải logo công ty lên'));
    await tester.pumpAndSettle();

    expect(repo.calls.last, 'uploadLogo logo.png');
    expect(find.text('Đã tải logo lên.'), findsOneWidget);
    expect(find.text('Đổi logo công ty'), findsOneWidget);
    expect(find.text('Bỏ logo'), findsOneWidget);
  });

  testWidgets('thư viện ảnh lỗi quyền thì báo, không tải lên', (tester) async {
    final repo = await _open(
      tester,
      pick: () async => throw PlatformException(code: 'photo_access_denied'),
    );

    await tester.tap(find.text('Tải logo công ty lên'));
    await tester.pumpAndSettle();

    expect(find.text('Không mở được thư viện ảnh.'), findsOneWidget);
    expect(repo.calls.where((c) => c.startsWith('uploadLogo')), isEmpty);
  });

  testWidgets('đang mở thư viện ảnh thì chạm lại không mở lần nữa', (
    tester,
  ) async {
    final pending = Completer<UploadFile?>();
    var opened = 0;
    await _open(
      tester,
      pick: () {
        opened++;
        return pending.future;
      },
    );

    await tester.tap(find.text('Tải logo công ty lên'));
    await tester.pump();
    await tester.tap(find.text('Tải logo công ty lên'), warnIfMissed: false);
    await tester.pump();
    expect(opened, 1);

    pending.complete(null);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tải logo công ty lên'));
    await tester.pump();
    expect(opened, 2);
  });

  testWidgets('nút Bỏ logo dùng kiểu nguy hiểm', (tester) async {
    final repo = FakeContractorRepository()
      ..homeData = NtHome.fromJson(
        ntHomeJson()..['profile'] = ntProfileJson(hasLogo: true),
      );
    await _open(tester, repo: repo);

    final button = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'Bỏ logo'),
    );
    expect(button.variant, AppButtonVariant.danger);
  });

  testWidgets('bỏ logo phải xác nhận', (tester) async {
    final repo = FakeContractorRepository()
      ..homeData = NtHome.fromJson(
        ntHomeJson()..['profile'] = ntProfileJson(hasLogo: true),
      );
    await _open(tester, repo: repo);

    await tester.tap(find.text('Bỏ logo'));
    await tester.pumpAndSettle();
    expect(find.text('Bỏ logo?'), findsOneWidget);
    await tester.tap(find.text('Bỏ logo').last);
    await tester.pumpAndSettle();

    expect(repo.calls.last, 'deleteLogo');
    expect(find.text('Tải logo công ty lên'), findsOneWidget);
  });

  testWidgets('đổi tên, cỡ, nhãn rồi lưu thì quay lại', (tester) async {
    final repo = await _open(tester);

    await tester.enterText(find.widgetWithText(TextField, 'Hùng Phát'), 'HP');
    await tester.tapAt(
      tester.getTopRight(find.byType(Slider)) + const Offset(-24, 24),
    );
    await tester.tap(find.text('Giữ nhãn "Vua Thầu xác minh"'));
    await tester.pump();
    expect(find.text('Vua Thầu xác minh'), findsNothing);

    await tester.tap(find.text('Lưu thay đổi'));
    await tester.pumpAndSettle();

    expect(repo.calls.last, 'saveBranding HP 3 false');
    expect(find.text('Đã lưu logo trên ảnh.'), findsOneWidget);
    expect(find.text('Mở'), findsOneWidget);
  });

  testWidgets('lưu lỗi thì báo lỗi, ở lại trang', (tester) async {
    final repo = await _open(tester);
    repo.nextError = const ApiException('Tên thương hiệu quá dài');

    await tester.tap(find.text('Lưu thay đổi'));
    await tester.pumpAndSettle();

    expect(find.text('Tên thương hiệu quá dài'), findsOneWidget);
    expect(find.text('Xem trước'), findsOneWidget);
  });

  testWidgets('tải logo lỗi thì báo lỗi', (tester) async {
    final repo = await _open(
      tester,
      picked: UploadFile(name: 'logo.png', bytes: Uint8List(0)),
    );
    repo.nextError = const ApiException('Ảnh quá lớn');

    await tester.tap(find.text('Tải logo công ty lên'));
    await tester.pumpAndSettle();

    expect(find.text('Ảnh quá lớn'), findsOneWidget);
    expect(find.text('Tải logo công ty lên'), findsOneWidget);
  });
}
