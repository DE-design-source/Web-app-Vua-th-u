import 'dart:typed_data';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_confirm.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_media.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import '../fake_contractor_settings_store.dart';
import '../fake_gallery_saver.dart';

ContractorCaptureController _controller({
  LocationService location = const FakeLocationService(),
}) => ContractorCaptureController(
  repository: FakeContractorRepository(),
  location: location,
  settings: FakeContractorSettingsStore(),
  gallery: FakeGallerySaver(),
);

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

Future<ContractorCaptureController> _media(WidgetTester tester) async {
  final c = _controller()
    ..addShot('1.png', Uint8List.fromList([1]), DateTime.utc(2026, 12, 5));
  await _pump(
    tester,
    ListenableBuilder(
      listenable: c,
      builder: (context, _) => NtCaptureMedia(controller: c),
    ),
  );
  return c;
}

void main() {
  testWidgets('chỉ có ảnh, không còn mục Video', (tester) async {
    await _media(tester);
    expect(find.byTooltip('Bỏ ảnh 1'), findsOneWidget);
    expect(find.textContaining('Video'), findsNothing);
  });

  testWidgets('bỏ ảnh phải hỏi lại; Hủy thì giữ ảnh', (tester) async {
    final c = await _media(tester);
    await tester.tap(find.byTooltip('Bỏ ảnh 1'));
    await tester.pumpAndSettle();
    expect(find.text('Bỏ ảnh này?'), findsOneWidget);
    expect(find.text('Ảnh chưa tải lên sẽ mất.'), findsOneWidget);
    expect(c.shots, hasLength(1));

    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(c.shots, hasLength(1));

    await tester.tap(find.byTooltip('Bỏ ảnh 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ'));
    await tester.pumpAndSettle();
    expect(c.shots, isEmpty);
  });

  testWidgets(
    'thẻ Dự án như mẫu: nhãn, địa chỉ, Chỉnh sửa mở danh sách dự án',
    (tester) async {
      final c = _controller(
        location: const FakeLocationService(
          LocationResult.ok(
            DevicePosition(lat: 16.0603, lng: 108.22, accuracy: 6),
          ),
        ),
      );
      await c.locate();
      c.selectProject(NtProject.fromJson(ntProjectJson()));
      var picks = 0;
      final note = TextEditingController();
      final anchor = FocusNode();
      addTearDown(note.dispose);
      addTearDown(anchor.dispose);
      await _pump(
        tester,
        NtCaptureConfirm(
          controller: c,
          note: note,
          noteAnchor: anchor,
          onPick: () => picks++,
        ),
      );
      expect(find.text('Dự án'), findsOneWidget);
      expect(find.text('12 Lê Lợi, Phường Hải Châu, Đà Nẵng'), findsOneWidget);
      expect(find.textContaining('Khớp vị trí GPS'), findsNothing);
      await tester.tap(find.text('Chỉnh sửa'));
      expect(picks, 1);
    },
  );
}
