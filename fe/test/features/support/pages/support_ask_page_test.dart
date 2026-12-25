import 'package:buildmap/features/support/pages/support_ask_page.dart';
import 'package:buildmap/features/support/pages/support_topic_page.dart';
import 'package:buildmap/features/support/support_ask_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_support_repository.dart';
import 'support_test_app.dart';

void main() {
  testWidgets('bước 1: chọn chủ đề rồi tiếp tục', (tester) async {
    final pushed = <String>[];
    await pumpSupport(tester, const SupportTopicPage(), pushed);
    expect(find.text('Bạn muốn hỏi về'), findsOneWidget);
    expect(
      find.text('Bước 1/2 · chọn chủ đề để chuyển đúng người trả lời'),
      findsOneWidget,
    );
    for (final title in [
      'Tiền, chuyển khoản',
      'Một hồ sơ',
      'Cách dùng app',
      'App bị lỗi',
      'Chuyện khác',
    ]) {
      expect(find.text(title), findsOneWidget);
    }
    expect(
      find.text('Khi nào nhận, thiếu tiền, đổi tài khoản · kế toán trả lời'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(pushed, isEmpty);
    await tester.tap(find.text('Một hồ sơ'));
    await tester.pump();
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(pushed, ['/support/new?topic=ho_so']);
  });

  testWidgets('bước 2 "Hồ sơ nào?": chọn hồ sơ, gửi câu hỏi, sang chat', (
    tester,
  ) async {
    final repo = FakeSupportRepository();
    final pushed = <String>[];
    await pumpSupport(
      tester,
      SupportAskPage(
        controller: SupportAskController(repo, topic: 'ho_so'),
        statusLabel: fakeStatusLabel,
        contractor: false,
      ),
      pushed,
    );
    expect(find.text('Hồ sơ nào?'), findsOneWidget);
    expect(find.text('Bước 2/2 · hồ sơ chưa xong xếp lên đầu'), findsOneWidget);
    expect(find.text('HS-01176 · Chờ duyệt'), findsOneWidget);
    expect(find.text('12 Lê Lợi, Hải Châu'), findsOneWidget);
    expect(find.text('Bạn muốn hỏi gì về HS-01176?'), findsOneWidget);
    expect(find.text('Khi nào chuyển tiền'), findsOneWidget);

    await tester.tap(find.text('Hồ sơ chưa duyệt'));
    await tester.pump();
    await tester.tap(find.text('Gửi câu hỏi'));
    await tester.pumpAndSettle();
    expect(repo.created, (
      topic: 'ho_so',
      text: 'Hồ sơ chưa duyệt',
      houseId: 1176,
    ));
    expect(pushed, ['/support/threads/3']);
  });

  testWidgets('nhà thầu: không gợi ý, ô nhập "Nhập câu hỏi…"', (tester) async {
    final repo = FakeSupportRepository();
    await pumpSupport(
      tester,
      SupportAskPage(
        controller: SupportAskController(repo, topic: 'xac_minh'),
        statusLabel: fakeStatusLabel,
        contractor: true,
      ),
      [],
    );
    expect(find.text('Xác minh tài khoản'), findsOneWidget);
    expect(find.text('Nhập câu hỏi…'), findsOneWidget);
    expect(find.text('Khi nào chuyển tiền'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Bao giờ xong?');
    await tester.tap(find.text('Gửi câu hỏi'));
    await tester.pumpAndSettle();
    expect(repo.created?.topic, 'xac_minh');
  });
}
