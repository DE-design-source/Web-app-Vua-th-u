import 'dart:async';
import 'dart:convert';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_router.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../features/appraisal/fake_appraisal_repository.dart';
import '../support/fakes.dart';

/// Mở trang hồ sơ 12 qua router thật; [appraiser]: CTV có cờ thẩm định viên.
Future<FakeServer> _open(
  WidgetTester tester, {
  required bool appraiser,
  int sheetStatus = 200,
}) async {
  tester.view.physicalSize = const Size(390, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final server = signedInServer()
    ..on('GET /me', {
      ...meJson,
      'user': {
        ...meJson['user']! as Map<String, Object?>,
        'appraiser': appraiser,
      },
    });
  if (sheetStatus == 200) {
    server.on('GET /houses/12/appraisal', appraisalJson());
  } else {
    server.fail(
      'GET /houses/12/appraisal',
      sheetStatus,
      error('Bạn không có quyền.'),
    );
  }
  final deps = AppDeps(
    api: server.client(),
    store: FakeSessionStore(token: 'tok'),
    location: const FakeLocationService(),
  );
  await deps.session.start();
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      theme: AppTheme.light,
      home: const SizedBox.shrink(),
      onGenerateRoute: (settings) => buildRoute(deps, settings),
    ),
  );
  unawaited(navigator.currentState?.pushNamed(AppRoutes.dossier(12)));
  await tester.pumpAndSettle();
  return server;
}

void main() {
  testWidgets(
    'thẩm định viên: khung Thẩm định công trình trước Lịch sử, lưu được',
    (tester) async {
      Object? body;
      final server = await _open(tester, appraiser: true);
      server.routes['PUT /houses/12/appraisal'] = (request) {
        body = jsonDecode(request.body);
        return (
          200,
          ok({
            'message': 'Đã lưu thẩm định.',
            'appraisal': appraisalJson(scores: {'ve_sinh': 3}),
          }),
        );
      };

      expect(find.text('Thẩm định công trình'), findsOneWidget);
      expect(
        find.text('Chấm từ 1 đến 4 sao cho từng tiêu chí'),
        findsOneWidget,
      );
      expect(find.text('Đã chấm 0/3'), findsOneWidget);
      expect(find.text('Ghi chú thẩm định'), findsOneWidget);
      expect(find.text('Điểm trung bình: 0/4'), findsOneWidget);
      final history = find.textContaining('Lịch sử (');
      if (history.evaluate().isNotEmpty) {
        expect(
          tester.getTopLeft(find.text('Thẩm định công trình')).dy,
          lessThan(tester.getTopLeft(history).dy),
        );
      }

      await tester.tap(find.byTooltip('3 sao cho Vệ Sinh Công Trình'));
      await tester.pump();
      expect(find.text('Đã chấm 1/3'), findsOneWidget);
      expect(find.text('Điểm trung bình: 3/4'), findsOneWidget);

      await tester.ensureVisible(find.text('Lưu thẩm định'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu thẩm định'));
      await tester.pumpAndSettle();
      expect(body, {
        'scores': {'ve_sinh': 3, 'be_tong': 0, 'an_toan': 0},
        'note': '',
      });
      expect(find.text('Đã lưu thẩm định.'), findsOneWidget);
    },
  );

  testWidgets('CTV thường: không có khung, không gọi phiếu', (tester) async {
    final server = await _open(tester, appraiser: false);
    expect(find.text('Thẩm định công trình'), findsNothing);
    expect(server.calls, isNot(contains('GET /houses/12/appraisal')));
  });

  testWidgets('tải phiếu lỗi (403): ẩn khung, trang hồ sơ vẫn bình thường', (
    tester,
  ) async {
    await _open(tester, appraiser: true, sheetStatus: 403);
    expect(find.text('Thẩm định công trình'), findsNothing);
    expect(find.text('Chi tiết hồ sơ'), findsOneWidget);
  });
}
