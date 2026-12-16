import 'dart:async';
import 'dart:convert';

import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:buildmap/features/dossier/pages/dossier_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

Future<FakeSessionStore> _open(
  WidgetTester tester,
  FakeServer server, {
  String? token,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final store = FakeSessionStore(token: token);
  await tester.pumpWidget(
    BuildMapApp(
      deps: AppDeps(
        api: server.client(),
        store: store,
        location: const FakeLocationService(),
      ),
    ),
  );
  await _pumpFrames(tester);
  await _closeCapture(tester);
  return store;
}

/// Khung ngắm có hiệu ứng lặp nên không chờ settle được khi máy ảnh đang mở.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

NavigatorState _navigator(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).first);

/// Khách vào app thì máy ảnh tự mở: đóng để thao tác trên khung khách.
Future<void> _closeCapture(WidgetTester tester) async {
  if (find.byType(CapturePage).evaluate().isEmpty) return;
  _navigator(tester).pop();
  await tester.pumpAndSettle();
}

/// Khách mở trang đăng nhập (chỉ có ô SĐT, không chọn vai trò).
Future<void> _openLogin(WidgetTester tester) async {
  unawaited(_navigator(tester).pushNamed(AppRoutes.login));
  await tester.pumpAndSettle();
  expect(find.text('Đăng nhập hoặc tạo tài khoản'), findsOneWidget);
}

Future<void> _tapContinue(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Tiếp tục'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Tiếp tục'));
  await tester.pumpAndSettle();
}

/// Cuộn danh sách hồ sơ tới thẻ có [text].
Future<Finder> _scrollTo(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.dragUntilVisible(
    finder,
    find.byType(CustomScrollView),
    const Offset(0, -200),
  );
  await tester.pumpAndSettle();
  return finder;
}

void main() {
  testWidgets('điện thoại bật chế độ tối: app vẫn nền trắng', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await _open(tester, FakeServer()..on('GET /config', configJson));
    final context = tester.element(find.byType(Navigator).first);
    expect(Theme.of(context).brightness, Brightness.light);
  });

  testWidgets('đăng nhập bằng SĐT đã có tài khoản', (tester) async {
    final bodies = <Object?>[];
    final server = signedInServer();
    server.routes['POST /auth/phone'] = (request) {
      bodies.add(jsonDecode(request.body));
      return (
        200,
        ok({
          'registered': true,
          'phone': '0900000001',
          'access_token': 'tok',
          'expires_in': 2592000,
          'user': meJson['user'],
        }),
      );
    };
    final store = await _open(tester, server);
    await _openLogin(tester);
    // Ô có sẵn "+84 ": gõ thiếu số 0 vẫn thành 0900000001.
    await tester.enterText(find.byType(TextField), '900000001');
    await _tapContinue(tester);
    expect(bodies, [
      {'phone': '0900000001', 'as': 'ctv'},
    ]);
    expect(find.text('Đăng nhập Vua Thầu Map'), findsNothing);
    expect(find.text('Chụp hình'), findsOneWidget);
    expect(await _scrollTo(tester, '12 Lê Lợi, Đà Nẵng'), findsOneWidget);
    expect(store.token, 'tok');
    expect(store.role, 'ctv');
  });

  testWidgets('SĐT sai báo ngay dưới ô nhập', (tester) async {
    final server = signedInServer();
    await _open(tester, server);
    await _openLogin(tester);
    await tester.enterText(find.byType(TextField), '123');
    await _tapContinue(tester);
    expect(find.textContaining('Số điện thoại chưa đúng'), findsOneWidget);
    expect(server.calls, isNot(contains('POST /auth/phone')));
  });

  testWidgets('SĐT mới: sang đăng ký rồi vào app', (tester) async {
    final server = signedInServer()
      ..on('POST /auth/phone', {
        'registered': false,
        'phone': '0912345678',
        'user': null,
        'access_token': '',
        'expires_in': 0,
      })
      ..on('POST /auth/register', {
        'access_token': 'new',
        'expires_in': 2592000,
        'user': meJson['user'],
      }, status: 201);
    final store = await _open(tester, server);
    await _openLogin(tester);
    await tester.enterText(find.byType(TextField), '0912345678');
    await _tapContinue(tester);
    expect(find.text('Bước 1/2'), findsOneWidget);
    expect(find.text('Bạn dùng Vua Thầu với vai trò nào?'), findsOneWidget);
    await tester.tap(find.text('Cộng tác viên'));
    await tester.pumpAndSettle();
    await _tapContinue(tester);
    expect(find.text('Vua Thầu cần vài thông tin'), findsOneWidget);
    expect(find.text('Số điện thoại'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'Trần B');
    await tester.ensureVisible(find.text('Bắt đầu dùng'));
    await tester.tap(find.text('Bắt đầu dùng'));
    await tester.pumpAndSettle();
    expect(store.token, 'new');
    expect(find.text('Chụp hình'), findsOneWidget);
  });

  testWidgets('mất mạng lúc mở app: thử lại được', (tester) async {
    final server = FakeServer()..fail('GET /config', 500, error('Máy chủ lỗi'));
    await _open(tester, server);
    expect(find.text('Máy chủ lỗi'), findsOneWidget);
    server.on('GET /config', configJson);
    await tester.tap(find.text('Thử lại'));
    await _pumpFrames(tester);
    await _closeCapture(tester);
    expect(find.byKey(const ValueKey('guest')), findsOneWidget);
  });

  testWidgets(
    'hết phiên ở trang hồ sơ: báo, xóa token, trang giữ lại tới khi quay lại',
    (tester) async {
      final server = signedInServer();
      final store = await _open(tester, server, token: 'tok');
      server.fail('GET /houses/12', 401, error('Hết phiên'));
      await tester.tap(await _scrollTo(tester, '12 Lê Lợi, Đà Nẵng'));
      await _pumpFrames(tester);
      expect(find.textContaining('hết hạn'), findsWidgets);
      await _closeCapture(tester);
      // Slide 36: trang hồ sơ không tự đóng khi hết phiên (giữ chữ đang gõ).
      expect(find.byType(DossierPage), findsOneWidget);
      _navigator(tester).pop();
      await tester.pumpAndSettle();
      expect(find.byType(DossierPage), findsNothing);
      expect(find.byKey(const ValueKey('guest')), findsOneWidget);
      expect(store.token, isNull);
    },
  );

  testWidgets('gửi duyệt chưa đủ điều kiện: báo lý do, hỏi trước khi thoát', (
    tester,
  ) async {
    final server = signedInServer()
      ..on('GET /houses/12', detailJson(kind: 'nha_pho', floors: 3))
      ..on('PUT /houses/12', {
        'message': 'Chưa gửi được: thiếu SĐT nhà thầu.',
        'submitted': false,
      });
    await _open(tester, server, token: 'tok');
    await tester.tap(await _scrollTo(tester, '12 Lê Lợi, Đà Nẵng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi duyệt'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa gửi được: thiếu SĐT nhà thầu.'), findsNWidgets(2));
    expect(server.calls, contains('PUT /houses/12'));
    final field = find.widgetWithText(TextField, '12 Lê Lợi, Đà Nẵng');
    await tester.ensureVisible(field);
    await tester.enterText(field, '15 Lê Lợi');
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Thoát khi chưa lưu?'), findsOneWidget);
  });

  testWidgets('trang hồ sơ: thẻ tiền, việc cần làm, chip lọc', (tester) async {
    final tabs = <String?>[];
    final server = signedInServer();
    server.routes['GET /ctv/home'] = (request) {
      tabs.add(request.url.queryParameters['tab']);
      return (200, ok(homeJson()));
    };
    await _open(tester, server, token: 'tok');
    expect(find.text('Chào A'), findsOneWidget);
    expect(find.text('Cộng tác viên'), findsOneWidget);
    expect(
      find.text('Còn 3 hồ sơ được duyệt nữa là kế toán chuyển khoản.'),
      findsOneWidget,
    );
    expect(find.text('2/5 hồ sơ'), findsOneWidget);
    expect(find.text('Hồ sơ của bạn'), findsOneWidget);
    expect(find.text('1 hồ sơ'), findsOneWidget);
    expect(await _scrollTo(tester, '1 ảnh lỗi'), findsOneWidget);
    expect(find.text('HS-00012 · 5/6 ảnh đạt · 01/12/2026'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 hồ sơ cần bạn xử lý'));
    await tester.pumpAndSettle();
    expect(tabs.last, 'can_lam');
  });

  testWidgets('thanh dưới: Hồ sơ, Chụp hình, Bản đồ', (tester) async {
    await _open(tester, signedInServer(), token: 'tok');
    expect(find.text('Hồ sơ'), findsOneWidget);
    expect(find.text('Chụp hình'), findsOneWidget);
    expect(find.text('Bản đồ'), findsOneWidget);
    expect(find.text('Thu nhập'), findsNothing);
    expect(find.text('Tài khoản'), findsNothing);
    expect(find.byTooltip('Ví'), findsOneWidget);
    expect(find.byTooltip('Tài khoản'), findsOneWidget);
  });

  testWidgets('Chụp hình: xong thì mở hồ sơ vừa tạo, về thì tải lại', (
    tester,
  ) async {
    final server = signedInServer();
    await _open(tester, server, token: 'tok');
    await tester.tap(find.text('Chụp hình'));
    // Khung ngắm có hiệu ứng lặp nên không chờ settle được.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CapturePage), findsOneWidget);
    final lists = server.calls.where((c) => c == 'GET /ctv/home').length;
    tester.state<NavigatorState>(find.byType(Navigator).first).pop(12);
    await tester.pumpAndSettle();
    expect(server.calls, contains('GET /houses/12'));
    expect(find.byType(DossierPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(DossierPage), findsNothing);
    expect(
      server.calls.where((c) => c == 'GET /ctv/home').length,
      greaterThan(lists),
    );
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('các trang không tràn ở 360, cỡ chữ $scale', (tester) async {
      await _open(tester, signedInServer(), token: 'tok', textScale: scale);
      expect(tester.takeException(), isNull);
      for (final page in ['Ví', 'Tài khoản']) {
        await tester.tap(find.byTooltip(page));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (page == 'Tài khoản') {
          expect(find.text('Nguyễn Văn A'), findsWidgets);
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Bản đồ'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('đăng xuất phải hỏi lại', (tester) async {
    final store = await _open(tester, signedInServer(), token: 'tok');
    await tester.tap(find.byTooltip('Tài khoản'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Đăng xuất'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(store.token, 'tok');
    await tester.tap(find.text('Đăng xuất').last);
    await _pumpFrames(tester);
    await _closeCapture(tester);
    expect(store.token, isNull);
    expect(find.byKey(const ValueKey('guest')), findsOneWidget);
  });
}
