import 'dart:typed_data';

import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_review.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_photo_share.dart';
import '../../../support/fakes.dart';
import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import '../fake_contractor_settings_store.dart';
import '../fake_gallery_saver.dart';

Future<ContractorCaptureController> _controller({
  bool saveToDevice = false,
  int shots = 2,
}) async {
  final c = ContractorCaptureController(
    repository: FakeContractorRepository(),
    location: const FakeLocationService(),
    settings: FakeContractorSettingsStore()..saveToDevice = saveToDevice,
    gallery: FakeGallerySaver(),
  );
  await c.load();
  for (var i = 0; i < shots; i++) {
    c.addShot('$i.jpg', Uint8List.fromList([i]), DateTime.utc(2026, 12, 5));
  }
  await c.saveShots();
  return c;
}

Future<void> _pump(
  WidgetTester tester,
  ContractorCaptureController c, {
  FakePhotoShare? share,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final note = TextEditingController();
  final anchor = FocusNode();
  addTearDown(note.dispose);
  addTearDown(anchor.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: NtCaptureReview(
        controller: c,
        note: note,
        noteAnchor: anchor,
        onPick: () {},
        onBack: () {},
        onUpload: () {},
        onSkip: () {},
        share: share ?? FakePhotoShare(isSupported: false),
      ),
    ),
  );
}

void main() {
  testWidgets('đã lưu vào máy: đầu trang "Đã lưu n ảnh về máy"', (
    tester,
  ) async {
    await _pump(tester, await _controller(saveToDevice: true));
    expect(find.text('Đã lưu 2 ảnh về máy'), findsOneWidget);
    expect(find.text('Tải ảnh lên hồ sơ năng lực?'), findsOneWidget);
    expect(find.text('Tải lên ngay'), findsOneWidget);
    expect(find.text('Bỏ qua'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chưa lưu vào máy: "Đã chụp n ảnh"', (tester) async {
    await _pump(tester, await _controller());
    expect(find.text('Đã chụp 2 ảnh'), findsOneWidget);
    expect(find.textContaining('về máy'), findsNothing);
  });

  testWidgets('dự án đã nhận: thẻ Dự án hiện địa chỉ và nút Chỉnh sửa', (
    tester,
  ) async {
    final c = await _controller()
      ..selectProject(NtProject.fromJson(ntProjectJson()));
    await _pump(tester, c);
    expect(find.text('12 Lê Lợi, Phường Hải Châu, Đà Nẵng'), findsOneWidget);
    expect(find.text('Dự án'), findsOneWidget);
    expect(find.text('Chỉnh sửa'), findsOneWidget);
  });

  testWidgets('chia sẻ được thì có nút Chia sẻ, mở bảng với đủ ảnh', (
    tester,
  ) async {
    final share = FakePhotoShare();
    await _pump(tester, await _controller(), share: share);
    await tester.tap(find.text('Chia sẻ'));
    await tester.pumpAndSettle();
    expect(share.shared, [
      ['0.jpg', '1.jpg'],
    ]);
  });

  testWidgets('máy không chia sẻ được tệp: không có nút Chia sẻ', (
    tester,
  ) async {
    await _pump(tester, await _controller());
    expect(find.text('Chia sẻ'), findsNothing);
  });

  testWidgets(
    'ba nút lấp đủ hàng: hai mép cách đều, không dư khoảng trắng bên phải',
    (tester) async {
      await _pump(tester, await _controller(shots: 1), share: FakePhotoShare());
      double right(String label) =>
          tester.getTopRight(find.widgetWithText(AppButton, label)).dx;
      double left(String label) =>
          tester.getTopLeft(find.widgetWithText(AppButton, label)).dx;
      final width = tester.getSize(find.byType(NtCaptureReview)).width;
      expect(width - right('Bỏ qua'), closeTo(left('Chia sẻ'), 1));
      expect(left('Bỏ qua') - right('Tải lên ngay'), closeTo(8, 1));
      expect(left('Tải lên ngay') - right('Chia sẻ'), closeTo(8, 1));
    },
  );

  testWidgets('rộng 360, chữ 1.3, đủ ba nút: không tràn', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final c = await _controller(saveToDevice: true, shots: 6)
      ..selectProject(NtProject.fromJson(ntProjectJson()));
    await _pump(tester, c, share: FakePhotoShare());
    expect(find.text('Chia sẻ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
