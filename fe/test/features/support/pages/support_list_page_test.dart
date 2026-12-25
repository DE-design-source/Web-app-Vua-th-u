import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/support/pages/support_home_page.dart';
import 'package:buildmap/features/support/pages/support_list_page.dart';
import 'package:buildmap/features/support/support_list_controller.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_support_repository.dart';
import '../support_json.dart';
import 'support_test_app.dart';

DateTime _now() => DateTime.utc(2026, 12, 25, 3);

void main() {
  testWidgets('danh sách "Hỗ trợ": dòng câu hỏi, tình trạng, chưa xem', (
    tester,
  ) async {
    final repo = FakeSupportRepository(
      threads: [
        SupportThread.fromJson(threadJson(unread: 2)),
        SupportThread.fromJson(
          threadJson(
            id: 4,
            topic: 'cach_dung',
            title: 'Cách chụp ảnh',
            status: 'closed',
            lastSender: 'ai',
            lastText: 'Chụp đủ 4 góc.',
          ),
        ),
      ],
    );
    final pushed = <String>[];
    await pumpSupport(
      tester,
      SupportListPage(controller: SupportListController(repo), clock: _now),
      pushed,
    );
    expect(find.text('Hỗ trợ'), findsOneWidget);
    expect(find.text('Tìm câu hỏi'), findsOneWidget);
    expect(find.text('Khi nào chuyển tiền'), findsOneWidget);
    expect(find.text('Đang chờ kế toán trả lời'), findsOneWidget);
    expect(find.text('Vua Thầu: Chụp đủ 4 góc.'), findsOneWidget);
    expect(find.text('Đã xong'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('20/12'), findsNWidgets(2));

    await tester.tap(find.text('Khi nào chuyển tiền'));
    await tester.pumpAndSettle();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hỏi mới'));
    await tester.pumpAndSettle();
    expect(pushed, ['/support/threads/3', '/support/new']);
  });

  testWidgets('chưa có câu hỏi, lỗi có nút thử lại', (tester) async {
    final repo = FakeSupportRepository(threads: []);
    await pumpSupport(
      tester,
      SupportListPage(controller: SupportListController(repo)),
      [],
    );
    expect(find.text('Chưa có câu hỏi'), findsOneWidget);

    final broken = FakeSupportRepository()
      ..failure = const ApiException('Mất mạng');
    await pumpSupport(
      tester,
      SupportListPage(
        key: UniqueKey(),
        controller: SupportListController(broken),
      ),
      [],
    );
    expect(find.text('Mất mạng'), findsOneWidget);
    broken.failure = null;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Khi nào chuyển tiền'), findsOneWidget);
  });

  testWidgets('nhà thầu "Hỏi Vua Thầu": 6 ô chủ đề và câu hỏi của bạn', (
    tester,
  ) async {
    final repo = FakeSupportRepository(
      threads: [
        SupportThread.fromJson(
          threadJson(topic: 'logo', title: 'Đổi logo', lastSender: 'staff'),
        ),
      ],
    );
    final pushed = <String>[];
    await pumpSupport(
      tester,
      SupportHomePage(controller: SupportListController(repo), clock: _now),
      pushed,
      size: const Size(390, 1200),
    );
    expect(find.text('Hỏi Vua Thầu'), findsOneWidget);
    expect(find.text('Chọn chủ đề cần hỏi'), findsOneWidget);
    for (final title in [
      'Xác minh tài khoản',
      'Logo trên ảnh',
      'Khám phá',
      'Công trình Vua Thầu ghi nhận',
      'Báo cáo cho khách',
      'Câu hỏi khác',
    ]) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.text('Chat với chuyên viên'), findsOneWidget);
    expect(find.text('Câu hỏi của bạn'), findsOneWidget);
    expect(find.text('Đã trả lời · 20/12'), findsOneWidget);

    await tester.tap(find.text('Xác minh tài khoản'));
    await tester.pumpAndSettle();
    expect(pushed, ['/support/new?topic=xac_minh']);
  });
}
