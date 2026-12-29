import 'dart:typed_data';

import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/widgets/capture_sign_in_promo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_dossier_repository.dart';

const _logo = 'Đăng nhập và đưa logo của bạn vào hình ảnh đầy chuyên nghiệp.';
const _leads = 'Đăng nhập và kết nối khách hàng tiềm năng mới cùng Vua Thầu.';

CaptureController _capture() => CaptureController(
  repository: FakeDossierRepository(),
  location: const FakeLocationService(),
  maxPhotos: 100,
  minPhotos: 5,
);

void _shoot(CaptureController c, int n) {
  for (var i = 0; i < n; i++) {
    c.addShot('a$i.jpg', Uint8List.fromList([i]), DateTime.utc(2026, 12, 29));
  }
}

Future<CaptureController> _open(
  WidgetTester tester, {
  bool guest = true,
  List<int>? signIns,
}) async {
  final controller = _capture();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: CaptureSignInPromo(
        controller: controller,
        isGuest: () => guest,
        onSignIn: (_) async => signIns?.add(controller.shotsTaken),
        child: const SizedBox.expand(),
      ),
    ),
  );
  return controller;
}

void main() {
  testWidgets('khách chụp tới ảnh 15 thì hiện hộp mời, bấm X tắt', (
    tester,
  ) async {
    final c = await _open(tester);
    _shoot(c, 14);
    await tester.pumpAndSettle();
    expect(find.text(_logo), findsNothing);

    _shoot(c, 1);
    await tester.pumpAndSettle();
    expect(find.text(_logo), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);

    // Bấm ra ngoài không tắt.
    await tester.tapAt(const Offset(5, 400));
    await tester.pumpAndSettle();
    expect(find.text(_logo), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    expect(find.text(_logo), findsNothing);
  });

  testWidgets('ảnh 30 hiện lại với câu khách hàng, ảnh 45 lại câu logo', (
    tester,
  ) async {
    final c = await _open(tester);
    _shoot(c, 15);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();

    _shoot(c, 14);
    await tester.pumpAndSettle();
    expect(find.text(_leads), findsNothing);
    _shoot(c, 1);
    await tester.pumpAndSettle();
    expect(find.text(_leads), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();

    _shoot(c, 15);
    await tester.pumpAndSettle();
    expect(find.text(_logo), findsOneWidget);
  });

  testWidgets('xoá ảnh không làm hộp mời hiện lại sớm', (tester) async {
    final c = await _open(tester);
    _shoot(c, 15);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();

    c.removeAt(0);
    _shoot(c, 1);
    await tester.pumpAndSettle();
    expect(find.text(_logo), findsNothing);
    expect(find.text(_leads), findsNothing);
  });

  testWidgets('bấm Đăng nhập thì mở đăng nhập', (tester) async {
    final signIns = <int>[];
    final c = await _open(tester, signIns: signIns);
    _shoot(c, 15);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text(_logo), findsNothing);
    expect(signIns, [15]);
  });

  testWidgets('đã đăng nhập thì không hiện', (tester) async {
    final c = await _open(tester, guest: false);
    _shoot(c, 30);
    await tester.pumpAndSettle();
    expect(find.text(_logo), findsNothing);
    expect(find.text(_leads), findsNothing);
  });
}
