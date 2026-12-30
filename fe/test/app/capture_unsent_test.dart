import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_router.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/features/auth/pages/register_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_capture_page.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/fake_auth_repository.dart';
import '../features/contractor/fake_gallery_saver.dart';
import '../support/fake_capture_settings_store.dart';
import '../support/fakes.dart';

/// Khung ngắm có hiệu ứng lặp nên không chờ settle được khi máy ảnh đang mở.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

NavigatorState _navigator(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).first);

/// Mở app ở màn chụp với 2 ảnh chưa gửi; không có [token] là khách.
Future<(AppDeps, FakeServer)> _open(
  WidgetTester tester, {
  String? token,
}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final server = signedInServer()
    ..on('GET /public/map', {
      'points': <Object?>[],
      'provinces': <Object?>[],
      'stale_days': 90,
    });
  final deps = AppDeps(
    api: server.client(),
    store: FakeSessionStore(token: token),
    location: const FakeLocationService(),
    captureSettings: FakeCaptureSettingsStore(),
    gallery: FakeGallerySaver(isSupported: false),
  );
  await tester.pumpWidget(BuildMapApp(deps: deps));
  await _frames(tester);
  _page(tester).controller.addPicked([
    for (var i = 0; i < 2; i++)
      ShotModel(name: 'a$i.jpg', bytes: Uint8List.fromList([i])),
  ]);
  await _frames(tester);
  return (deps, server);
}

CapturePage _page(WidgetTester tester) =>
    tester.widget<CapturePage>(find.byType(CapturePage, skipOffstage: false));

/// Khách bấm nút Tài khoản trên màn chụp, rồi Đăng nhập.
Future<void> _openLogin(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Tài khoản và cài đặt'));
  await _frames(tester);
  await tester.tap(find.text('Đăng nhập'));
  await _frames(tester);
}

void main() {
  testWidgets('CTV đăng xuất từ màn chụp: hộp hỏi nói rõ ảnh chưa gửi sẽ mất', (
    tester,
  ) async {
    await _open(tester, token: 'tok');
    await tester.tap(find.byTooltip('Tài khoản và cài đặt'));
    await _frames(tester);
    await tester.scrollUntilVisible(find.text('Đăng xuất'), 200);
    await tester.tap(find.text('Đăng xuất'));
    await _frames(tester);
    expect(find.textContaining('2 ảnh chưa gửi'), findsOneWidget);
  });

  testWidgets('khách vào bằng nhà thầu từ Tài khoản: báo ảnh chưa gửi', (
    tester,
  ) async {
    final (deps, server) = await _open(tester);
    server.on('GET /me', contractorMeJson);
    await _openLogin(tester);
    await deps.session.signIn('tok', '0912345678');
    await _frames(tester);
    expect(find.byType(CapturePage, skipOffstage: false), findsNothing);
    expect(find.textContaining('chưa gửi'), findsOneWidget);
  });

  testWidgets('khách vào bằng CTV từ Tài khoản: thanh tab CTV, bấm là tới', (
    tester,
  ) async {
    final (deps, server) = await _open(tester);
    await _openLogin(tester);
    await deps.session.signIn('tok', '0900000001');
    await _frames(tester);
    expect(_page(tester).controller.shots, hasLength(2));
    expect(_page(tester).controller.checkPhotos, isFalse);
    expect(find.text('Khám phá'), findsNothing);
    expect(find.text('Hồ sơ'), findsOneWidget);

    await tester.tap(find.text('Bản đồ'));
    await _frames(tester);
    await tester.tap(find.text('Bỏ và thoát'));
    await _frames(tester);
    expect(server.calls, contains('GET /ctv/map'));
  });

  testWidgets('"Để sau" ở đăng ký CTV: về đăng nhập, màn chụp còn ảnh', (
    tester,
  ) async {
    await _open(tester);
    await _openLogin(tester);
    unawaited(
      _navigator(tester).pushNamed(AppRoutes.register, arguments: '0912345678'),
    );
    await _frames(tester);
    expect(find.byType(RegisterPage), findsOneWidget);
    await tester.tap(find.text('Để sau'));
    await _frames(tester);
    expect(find.byType(RegisterPage), findsNothing);
    expect(_page(tester).controller.shots, hasLength(2));
  });

  testWidgets('nhà thầu hết phiên: giữ màn chụp, Tải lên đòi đúng tài khoản', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = signedInServer()..on('GET /me', contractorMeJson);
    final deps = AppDeps(
      api: server.client(),
      store: FakeSessionStore(token: 'tok'),
      location: const FakeLocationService(),
      gallery: FakeGallerySaver(),
    );
    await tester.pumpWidget(BuildMapApp(deps: deps));
    await _frames(tester);
    final capture = find.byType(ContractorCapturePage, skipOffstage: false);
    expect(capture, findsOneWidget);

    unawaited(deps.session.signOut(expired: true));
    await _frames(tester);
    expect(capture, findsOneWidget);

    final page = tester.widget<ContractorCapturePage>(capture);
    final context = tester.element(capture);
    Future<List<bool>> ask() async {
      final results = <bool>[];
      unawaited(page.ensureSignedIn?.call(context).then(results.add));
      await _frames(tester);
      return results;
    }

    final waiting = await ask();
    expect(waiting, isEmpty);
    await tester.tap(find.text('Đăng nhập').last);
    await _frames(tester);
    server.on('GET /me', meJson);
    await deps.session.signIn('tok', '0900000001');
    await _frames(tester);
    expect(waiting, [false]);
    expect(find.textContaining('tài khoản nhà thầu khác'), findsOneWidget);
    expect(capture, findsOneWidget);

    server.on('GET /me', contractorMeJson);
    await deps.session.signIn('tok', '0912345678');
    await _frames(tester);
    expect(await ask(), [true]);
  });

  test('hết phiên: giữ cả màn chụp của nhà thầu', () {
    expect(keepsUnsentCapture('/nt/capture'), isTrue);
    expect(keepsUnsentCapture('/nt/projects/3/capture'), isTrue);
    expect(keepsUnsentCapture('/nt/sites/3/capture'), isTrue);
    expect(keepsUnsentCapture('/nt/projects/3'), isFalse);
    expect(keepsUnsentCapture('/nt/projects/x/capture'), isFalse);
  });
}
