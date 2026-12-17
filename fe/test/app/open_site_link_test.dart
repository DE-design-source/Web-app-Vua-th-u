import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/home_shell.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:buildmap/features/site/pages/public_site_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

FakeServer _server() => FakeServer()
  ..on('GET /config', configJson)
  ..on('GET /public/map', {
    'points': <Object?>[],
    'provinces': <Object?>[],
    'stale_days': 90,
  })
  ..on('GET /public/projects/7', {
    'id': 7,
    'address': '44E Võ Thị Sáu',
    'province_name': 'TP. Hồ Chí Minh',
    'stage': 'Xây phần thô',
    'floors': null,
    'contractor': 'Thiết Thạch',
    'at': '2026-12-09T17:52:38.49+07:00',
    'lat': 10.78,
    'lng': 106.69,
    'photos': <Object?>[],
  });

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets(
    'link chung /app/?site=7: khách vào thẳng trang công trình, không mở máy ảnh',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final server = _server();
      final deps = AppDeps(
        api: server.client(),
        store: FakeSessionStore(),
        location: const FakeLocationService(),
        openSite: 7,
      );
      await tester.pumpWidget(BuildMapApp(deps: deps));
      await _pumpFrames(tester);

      expect(find.byType(CapturePage), findsNothing);
      expect(find.byType(PublicSitePage), findsOneWidget);
      expect(server.calls, contains('GET /public/projects/7'));
      expect(deps.openSite, isNull);

      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      expect(find.byType(HomeShell), findsOneWidget);
      expect(find.byType(PublicSitePage), findsNothing);
    },
  );
}
