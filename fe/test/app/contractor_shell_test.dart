import 'dart:async';

import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/features/contractor/pages/contractor_account_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_capture_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_explore_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_home_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_projects_page.dart';
import 'package:buildmap/shared/layout/app_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/fake_auth_repository.dart' show contractorMeJson;
import '../features/contractor/contractor_json.dart';
import '../features/contractor/fake_contractor_settings_store.dart';
import '../support/fakes.dart';

FakeServer contractorServer() => FakeServer()
  ..on('GET /config', configJson)
  ..on('GET /me', contractorMeJson)
  ..on('GET /nt/home', ntHomeJson())
  ..on('GET /nt/explore', {
    'items': [ntExploreJson()],
  })
  ..on('GET /nt/projects', {
    'rows': [ntProjectJson()],
  })
  ..on('GET /feedback/ask', {'ask': false, 'photos': 0});

/// Mở app với phiên nhà thầu đã lưu; [autoCapture] bật tự mở máy ảnh lần đầu.
Future<AppDeps> openContractorApp(
  WidgetTester tester,
  FakeServer server, {
  bool autoCapture = false,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final deps = AppDeps(
    api: server.client(),
    store: FakeSessionStore(token: 'tok', role: 'nhathau'),
    location: const FakeLocationService(),
    contractorSettings: FakeContractorSettingsStore(),
    ntAutoCapture: autoCapture,
  );
  await tester.pumpWidget(BuildMapApp(deps: deps));
  if (autoCapture) {
    await _pumpCamera(tester);
  } else {
    await tester.pumpAndSettle();
  }
  return deps;
}

/// Màn chụp có hiệu ứng lặp nên không chờ settle được.
/// Tab ở thanh dưới (chữ cùng tên có thể có trong trang).
Finder _tab(String label) => find.text(label).last;

Future<void> _pumpCamera(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void _closeCamera(WidgetTester tester, [Object? result]) =>
    tester.state<NavigatorState>(find.byType(Navigator).first).pop(result);

/// Đếm cả màn chụp bị che bên dưới (route chồng nhau).
Finder _captures() => find.byType(ContractorCapturePage, skipOffstage: false);

int _count(FakeServer server, String call) =>
    server.calls.where((c) => c == call).length;

void main() {
  testWidgets('mở app lần đầu: tự mở máy ảnh một lần, đóng thì về Trang chủ', (
    tester,
  ) async {
    final server = contractorServer();
    final deps = await openContractorApp(tester, server, autoCapture: true);
    expect(find.byType(ContractorCapturePage), findsOneWidget);
    expect(deps.ntAutoCapture, isFalse);
    _closeCamera(tester);
    await tester.pumpAndSettle();
    expect(find.byType(ContractorCapturePage), findsNothing);
    expect(find.byType(ContractorHomePage), findsOneWidget);
    expect(server.calls, contains('GET /feedback/ask'));
  });

  testWidgets('đã tự mở máy ảnh rồi thì không mở lại', (tester) async {
    await openContractorApp(tester, contractorServer());
    expect(find.byType(ContractorCapturePage), findsNothing);
    expect(find.byType(ContractorHomePage), findsOneWidget);
  });

  testWidgets('Chụp ảnh xong: tải lại Trang chủ', (tester) async {
    final server = contractorServer();
    await openContractorApp(tester, server);
    await tester.tap(find.text('Chụp ảnh'));
    await _pumpCamera(tester);
    expect(find.byType(ContractorCapturePage), findsOneWidget);
    final before = _count(server, 'GET /nt/home');
    _closeCamera(tester, true);
    await tester.pumpAndSettle();
    expect(_count(server, 'GET /nt/home'), greaterThan(before));
  });

  testWidgets('bấm Chụp ảnh hai lần liền: chỉ mở một màn chụp', (tester) async {
    await openContractorApp(tester, contractorServer());
    final shell = tester.widget<AppShell>(find.byType(AppShell));
    shell.onCenter();
    shell.onCenter();
    await _pumpCamera(tester);
    expect(_captures(), findsOneWidget);
    _closeCamera(tester);
    await tester.pumpAndSettle();
    expect(_captures(), findsNothing);
    expect(find.byType(ContractorHomePage), findsOneWidget);
  });

  testWidgets('đang tự mở máy ảnh: bấm chụp ở Trang chủ không mở thêm', (
    tester,
  ) async {
    await openContractorApp(tester, contractorServer(), autoCapture: true);
    final home = tester.widget<ContractorHomePage>(
      find.byType(ContractorHomePage, skipOffstage: false),
    );
    home.onCapture();
    await _pumpCamera(tester);
    expect(_captures(), findsOneWidget);
    _closeCamera(tester);
    await tester.pumpAndSettle();
    expect(_captures(), findsNothing);
  });

  testWidgets(
    'đóng máy ảnh khi chưa gửi: vẫn tải lại (dự án có thể vừa tạo trong lúc chụp)',
    (tester) async {
      final server = contractorServer();
      await openContractorApp(tester, server);
      await tester.tap(find.text('Chụp ảnh'));
      await _pumpCamera(tester);
      final before = _count(server, 'GET /nt/home');
      _closeCamera(tester);
      await tester.pumpAndSettle();
      expect(_count(server, 'GET /nt/home'), greaterThan(before));
    },
  );

  testWidgets('chụp xong mở báo cáo: không hỏi đánh giá đè lên báo cáo', (
    tester,
  ) async {
    final server = contractorServer()
      ..on('GET /feedback/ask', {'ask': true, 'photos': 3});
    await openContractorApp(tester, server);
    await tester.tap(find.text('Chụp ảnh'));
    await _pumpCamera(tester);
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushReplacement(
            MaterialPageRoute<void>(builder: (_) => const Text('Báo cáo giả')),
            result: true,
          ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Báo cáo giả'), findsOneWidget);
    expect(server.calls, isNot(contains('GET /feedback/ask')));
  });

  testWidgets('quay về từ Cài đặt hồ sơ: Trang chủ tải lại', (tester) async {
    final server = contractorServer();
    await openContractorApp(tester, server);
    await tester.tap(find.byTooltip('Tài khoản & cài đặt'));
    await tester.pumpAndSettle();
    final before = _count(server, 'GET /nt/home');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_count(server, 'GET /nt/home'), greaterThan(before));
  });

  testWidgets('tab chỉ dựng khi mở lần đầu', (tester) async {
    final server = contractorServer();
    await openContractorApp(tester, server);
    expect(find.byType(ContractorProjectsPage), findsNothing);
    expect(server.calls, isNot(contains('GET /nt/explore')));
    await tester.tap(_tab('Dự án'));
    await tester.pumpAndSettle();
    expect(find.byType(ContractorProjectsPage), findsOneWidget);
    await tester.tap(_tab('Khám phá'));
    await tester.pumpAndSettle();
    expect(find.byType(ContractorExplorePage), findsOneWidget);
    expect(server.calls, contains('GET /nt/explore'));
    await tester.tap(_tab('Bản đồ'));
    await tester.pumpAndSettle();
    final map = tester.widget<ContractorExplorePage>(
      find.byType(ContractorExplorePage),
    );
    expect(map.initialMap, isTrue);
    expect(find.textContaining('dự án có vị trí GPS'), findsOneWidget);
    expect(server.calls, contains('GET /nt/projects'));
    expect(find.byType(ContractorAccountPage), findsNothing);
  });

  testWidgets('nút Tài khoản & cài đặt ở Trang chủ mở trang Cài đặt', (
    tester,
  ) async {
    await openContractorApp(tester, contractorServer());
    await tester.tap(find.byTooltip('Tài khoản & cài đặt'));
    await tester.pumpAndSettle();
    expect(find.byType(ContractorAccountPage), findsOneWidget);
    expect(find.text('Cài đặt hồ sơ'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ContractorAccountPage), findsNothing);
    expect(find.byType(ContractorHomePage), findsOneWidget);
  });

  testWidgets('bấm lại tab đang mở: tải lại', (tester) async {
    final server = contractorServer();
    await openContractorApp(tester, server);
    final before = _count(server, 'GET /nt/home');
    await tester.tap(_tab('Trang chủ'));
    await tester.pumpAndSettle();
    expect(_count(server, 'GET /nt/home'), greaterThan(before));
  });

  testWidgets(
    'Đăng dự án ở Trang chủ: tab Dự án tải lại, giữ bộ lọc đang chọn',
    (tester) async {
      final server = contractorServer();
      await openContractorApp(tester, server);
      await tester.tap(_tab('Dự án'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hoàn thành'));
      await tester.pumpAndSettle();
      expect(find.text('Không có dự án hoàn thành'), findsOneWidget);

      await tester.tap(_tab('Trang chủ'));
      await tester.pumpAndSettle();
      server.on(
        'GET /nt/home',
        ntHomeJson(
          projects: [
            ntProjectJson(),
            ntProjectJson(
              id: 6,
              name: 'Biệt thự Sơn Trà',
              status: 'hoan_thanh',
            ),
          ],
        ),
      );
      await tester.ensureVisible(find.text('Đăng dự án'));
      await tester.tap(find.text('Đăng dự án'));
      await tester.pumpAndSettle();
      _closeCamera(tester, true);
      await tester.pumpAndSettle();

      await tester.tap(_tab('Dự án'));
      await tester.pumpAndSettle();
      Finder inProjects(String text) => find.descendant(
        of: find.byType(ContractorProjectsPage),
        matching: find.text(text),
      );
      expect(inProjects('Biệt thự Sơn Trà'), findsOneWidget);
      expect(inProjects('Nhà phố Hải Châu'), findsNothing);
      expect(inProjects('Không có dự án hoàn thành'), findsNothing);
    },
  );

  for (final scale in [1.0, 1.3]) {
    testWidgets('các tab không tràn ở 360, cỡ chữ $scale', (tester) async {
      await openContractorApp(tester, contractorServer(), textScale: scale);
      expect(tester.takeException(), isNull);
      for (final tab in ['Dự án', 'Khám phá', 'Bản đồ', 'Trang chủ']) {
        await tester.tap(_tab(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: tab);
      }
    });
  }
}
