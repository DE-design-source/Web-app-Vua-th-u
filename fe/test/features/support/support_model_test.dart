import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/features/support/support_topics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support_json.dart';

void main() {
  test('câu hỏi đọc đủ trường, hồ sơ gắn kèm', () {
    final t = SupportThread.fromJson(
      threadJson(
        topic: 'ho_so',
        house: houseJson(),
        staffName: 'Lan',
        lastSender: 'staff',
        unread: 2,
      ),
    );
    expect(t.id, 3);
    expect(t.isOpen, isTrue);
    expect(t.house?.code, 'HS-01176');
    expect(t.house?.photos, 5);
    expect(t.staffName, 'Lan');
    expect(t.lastSender, SupportSender.staff);
    expect(t.unread, 2);
    expect(t.lastAt, DateTime.utc(2026, 12, 20, 2, 30));
    expect(t.needsRating, isFalse);
  });

  test('đã đóng, chưa đánh giá thì cần đánh giá', () {
    final t = SupportThread.fromJson(threadJson(status: 'closed'));
    expect(t.needsRating, isTrue);
    final rated = SupportThread.fromJson(
      threadJson(status: 'closed', rating: 3),
    );
    expect(rated.rating, 3);
    expect(rated.needsRating, isFalse);
  });

  test('sai kiểu báo lỗi dữ liệu', () {
    expect(
      () => SupportThread.fromJson({...threadJson(), 'id': 'x'}),
      throwsA(isA<ApiException>()),
    );
  });

  test('tin, giờ làm việc, số chưa xem', () {
    final c = SupportConversation.fromJson(conversationJson(openNow: false));
    expect(c.messages.map((m) => m.sender), [
      SupportSender.user,
      SupportSender.ai,
    ]);
    expect(c.hours.openNow, isFalse);
    expect(c.hours.nextOpen, '8:00 sáng mai');
    expect(SupportSender.of('lạ'), SupportSender.system);
    final u = SupportUnread.fromJson({'count': 1, 'latest': threadJson()});
    expect(u.count, 1);
    expect(u.latest?.id, 3);
    expect(SupportUnread.fromJson({'count': 0, 'latest': null}).latest, isNull);
  });

  test('dòng tình trạng và tin cuối trong danh sách', () {
    final waiting = SupportThread.fromJson(threadJson());
    expect(
      supportStatusText(waiting, contractor: false),
      'Đang chờ kế toán trả lời',
    );
    final done = SupportThread.fromJson(threadJson(status: 'closed'));
    expect(supportStatusText(done, contractor: false), 'Đã xong');
    expect(supportStatusText(done, contractor: true), 'Xong');
    final answered = SupportThread.fromJson(
      threadJson(topic: 'logo', lastSender: 'staff', lastText: 'Đã đổi'),
    );
    expect(supportStatusText(answered, contractor: true), 'Đã trả lời · 20/12');
    expect(supportLastText(answered), 'Vua Thầu: Đã đổi');
    expect(supportLastText(waiting), 'Bao giờ em nhận tiền?');
  });
}
