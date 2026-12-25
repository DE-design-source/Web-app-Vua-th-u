import 'package:buildmap/features/support/pages/support_chat_page.dart';
import 'package:buildmap/features/support/support_chat_controller.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_support_repository.dart';
import '../support_json.dart';
import 'support_test_app.dart';

DateTime _now() => DateTime.utc(2026, 12, 20, 3);

Future<FakeSupportRepository> _open(
  WidgetTester tester,
  Map<String, Object?> conversation, {
  bool contractor = false,
}) async {
  final repo = FakeSupportRepository(
    conversation: SupportConversation.fromJson(conversation),
  );
  await pumpSupport(
    tester,
    SupportChatPage(
      controller: SupportChatController(repo, 3),
      statusLabel: fakeStatusLabel,
      contractor: contractor,
      pickPhoto: null,
      clock: _now,
    ),
    [],
  );
  return repo;
}

void main() {
  testWidgets('trong giờ: đầu trang, mốc ngày, trợ lý, gửi tin', (
    tester,
  ) async {
    final repo = await _open(tester, conversationJson());
    expect(find.text('VT'), findsOneWidget);
    expect(find.text('Hỗ trợ Vua Thầu'), findsOneWidget);
    expect(find.text('Thường trả lời trong 15 phút'), findsOneWidget);
    expect(find.text('Hôm nay'), findsOneWidget);
    expect(find.text('Trợ lý Vua Thầu'), findsOneWidget);
    expect(find.text('Kế toán chuyển tiền vào thứ sáu.'), findsOneWidget);
    expect(find.text('Tin nhắn'), findsOneWidget);
    expect(find.text('Đã nhận · sẽ trả lời trong giờ làm việc'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Cảm ơn');
    await tester.tap(find.byTooltip('Gửi'));
    await tester.pumpAndSettle();
    expect(repo.sent, ['Cảm ơn']);
    expect(find.text('Cảm ơn'), findsOneWidget);
  });

  testWidgets('ngoài giờ, có hồ sơ, tin hệ thống', (tester) async {
    await _open(
      tester,
      conversationJson(
        openNow: false,
        thread: threadJson(topic: 'ho_so', house: houseJson()),
        messages: [
          messageJson(),
          messageJson(
            id: 12,
            sender: 'system',
            body: 'Ngoài giờ, trả lời từ 8:00 sáng mai.',
          ),
        ],
      ),
      contractor: true,
    );
    expect(find.text('Ngoài giờ, trả lời từ 8:00 sáng mai'), findsOneWidget);
    expect(find.text('HS-01176 · Chờ duyệt'), findsOneWidget);
    expect(find.text('12 Lê Lợi, Hải Châu · 5 ảnh'), findsOneWidget);
    expect(find.text('Ngoài giờ, trả lời từ 8:00 sáng mai.'), findsOneWidget);
    expect(
      find.text('Đã nhận · sẽ trả lời trong giờ làm việc'),
      findsOneWidget,
    );
    expect(find.text('Nhập câu hỏi…'), findsOneWidget);
  });

  testWidgets('kế toán đang xử lý: đầu trang theo tên nhân viên', (
    tester,
  ) async {
    await _open(
      tester,
      conversationJson(
        thread: threadJson(staffName: 'Chị Lan', lastSender: 'staff'),
        messages: [
          messageJson(),
          messageJson(
            id: 13,
            sender: 'staff',
            senderName: 'Chị Lan',
            body: 'Thứ sáu nhé.',
          ),
        ],
      ),
    );
    expect(find.text('Kế toán · Khi nào chuyển tiền'), findsOneWidget);
    expect(find.text('Chị Lan đang xử lý'), findsOneWidget);
    expect(find.text('Chị Lan'), findsOneWidget);
  });

  testWidgets('đã đóng chưa đánh giá: gửi đánh giá, mở lại', (tester) async {
    final repo = await _open(
      tester,
      conversationJson(thread: threadJson(status: 'closed')),
    );
    expect(find.text('Đã giải quyết xong'), findsOneWidget);
    expect(find.text('Câu trả lời có giúp được bạn không?'), findsOneWidget);
    expect(find.text('Góp ý thêm (không bắt buộc)'), findsOneWidget);
    expect(find.text('Tin nhắn'), findsNothing);
    await tester.tap(find.text('Rất tốt'));
    await tester.pump();
    await tester.tap(find.text('Gửi đánh giá'));
    await tester.pumpAndSettle();
    expect(repo.rated, (3, ''));

    await tester.tap(find.text('Vẫn chưa xong, mở lại câu hỏi'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('reopen 3'));
  });
}
