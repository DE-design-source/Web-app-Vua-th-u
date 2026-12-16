import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/storage/session_cache_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

AppDeps _deps(FakeServer server, SessionCacheStore cache) => AppDeps(
  api: server.client(),
  store: FakeSessionStore(token: 'tok'),
  location: const FakeLocationService(),
  sessionCache: cache,
)..ctvAutoCapture = false;

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

FakeServer _offline() => FakeServer()
  ..fail('GET /config', 503, error('Máy chủ bận.'))
  ..fail('GET /me', 503, error('Máy chủ bận.'));

void main() {
  testWidgets(
    'mở app mất mạng, còn phiên và bản nhớ: vào app, báo "Đang ngoại tuyến"',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cache = MemorySessionCacheStore();
      await _deps(signedInServer(), cache).session.start();

      final deps = _deps(_offline(), cache);
      await tester.pumpWidget(BuildMapApp(deps: deps));
      await _frames(tester);

      expect(find.textContaining('Đang ngoại tuyến'), findsOneWidget);
      expect(deps.session.offline, isTrue);
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets('mất mạng, chưa có bản nhớ: vẫn màn lỗi "Thử lại"', (
    tester,
  ) async {
    final deps = _deps(_offline(), MemorySessionCacheStore());
    await tester.pumpWidget(BuildMapApp(deps: deps));
    await _frames(tester);
    expect(find.textContaining('Đang ngoại tuyến'), findsNothing);
    expect(find.text('Thử lại'), findsOneWidget);
  });
}
