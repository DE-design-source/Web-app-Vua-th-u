import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/device/push_tap.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../features/support/support_json.dart';
import '../support/fakes.dart';
import 'contractor_shell_test.dart' show contractorServer, openContractorApp;

Map<String, Object?> _unread() => {
  'count': 1,
  'latest': threadJson(
    topic: 'ho_so',
    house: houseJson(),
    lastSender: 'staff',
    lastText: 'Hồ sơ thiếu ảnh mặt tiền.',
    unread: 1,
  ),
};

bool _dot(WidgetTester tester) => tester
    .widget<Badge>(
      find.descendant(
        of: find.byTooltip('Hỗ trợ'),
        matching: find.byType(Badge),
      ),
    )
    .isLabelVisible;

class _Taps implements PushTapSource {
  const _Taps(this.types);

  final List<String> types;

  @override
  Stream<String> taps() => Stream.fromIterable(types);
}

Future<void> _openCtv(
  WidgetTester tester,
  FakeServer server, {
  PushTapSource taps = const NoPushTapSource(),
}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final deps = AppDeps(
    api: server.client(),
    store: FakeSessionStore(token: 'tok'),
    location: const FakeLocationService(),
    pushTaps: taps,
  )..ctvAutoCapture = false;
  await tester.pumpWidget(BuildMapApp(deps: deps));
  await tester.pumpAndSettle();
}

void main() {
  test('mã thông báo chat hỗ trợ', () {
    expect(supportThreadOfPush('support:12'), 12);
    expect(supportThreadOfPush('ping'), isNull);
  });

  testWidgets('bấm thông báo "support:3" mở đúng câu hỏi', (tester) async {
    final server = signedInServer()
      ..on('GET /support/unread', {'count': 0, 'latest': null})
      ..on('GET /support/threads/3', conversationJson());
    await _openCtv(tester, server, taps: const _Taps(['ping', 'support:3']));
    expect(find.text('Kế toán chuyển tiền vào thứ sáu.'), findsOneWidget);
    expect(server.calls, contains('GET /support/threads/3'));
  });

  testWidgets('CTV: có trả lời thì báo một lần, nút Hỗ trợ có chấm đỏ', (
    tester,
  ) async {
    final server = signedInServer()
      ..on('GET /support/unread', _unread())
      ..on('GET /support/threads', [threadJson()]);
    await _openCtv(tester, server);

    expect(find.text('Có trả lời về HS-01176'), findsOneWidget);
    expect(find.text('Hồ sơ thiếu ảnh mặt tiền.'), findsOneWidget);
    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    expect(find.text('Có trả lời về HS-01176'), findsNothing);
    expect(_dot(tester), isTrue);

    await tester.tap(find.byTooltip('Hỗ trợ'));
    await tester.pumpAndSettle();
    expect(find.text('Hỏi mới'), findsOneWidget);
    expect(find.text('Khi nào chuyển tiền'), findsOneWidget);
    // Về lại trang gốc: tin đó đã báo nên không báo lại.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Có trả lời về HS-01176'), findsNothing);
  });

  testWidgets('CTV: không có trả lời mới thì không có chấm đỏ', (tester) async {
    final server = signedInServer()
      ..on('GET /support/unread', {'count': 0, 'latest': null});
    await _openCtv(tester, server);
    expect(find.byTooltip('Hỗ trợ'), findsOneWidget);
    expect(_dot(tester), isFalse);
  });

  testWidgets('nhà thầu: nút Hỗ trợ ở Trang chủ mở "Hỏi Vua Thầu"', (
    tester,
  ) async {
    final server = contractorServer()
      ..on('GET /support/unread', {'count': 2, 'latest': null})
      ..on('GET /support/threads', <Object>[]);
    await openContractorApp(tester, server);
    expect(_dot(tester), isTrue);
    await tester.tap(find.byTooltip('Hỗ trợ'));
    await tester.pumpAndSettle();
    expect(find.text('Hỏi Vua Thầu'), findsOneWidget);
    expect(find.text('Chưa có câu hỏi'), findsOneWidget);
  });
}
