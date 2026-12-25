import 'dart:typed_data';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/support/support_ask_controller.dart';
import 'package:buildmap/features/support/support_chat_controller.dart';
import 'package:buildmap/features/support/support_list_controller.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/features/support/support_unread_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_support_repository.dart';
import 'support_json.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('danh sách: tải, tìm, lỗi', () async {
    final repo = FakeSupportRepository();
    final c = SupportListController(repo);
    await c.load();
    expect(c.items.single.id, 3);
    expect(c.loading, isFalse);
    await c.search(' tiền ');
    expect(repo.queries.last, 'tiền');
    repo.failure = const ApiException('Mất mạng');
    await c.load();
    expect(c.error, 'Mất mạng');
    expect(c.items, hasLength(1));
    c.dispose();
  });

  test('chat: tải, gửi thêm tin, đánh giá, mở lại', () async {
    final repo = FakeSupportRepository();
    final c = SupportChatController(repo, 3);
    await c.load();
    expect(c.messages, hasLength(2));
    expect(await c.send('  '), isFalse);
    expect(await c.send('Cảm ơn'), isTrue);
    expect(repo.sent, ['Cảm ơn']);
    expect(repo.calls, ['open 3', 'send 3', 'open 3']);
    expect(await c.rate(3, ' tốt '), isTrue);
    expect(repo.rated, (3, 'tốt'));
    expect(await c.reopen(), isTrue);
    final photo = UploadFile(name: 'a.jpg', bytes: Uint8List(1));
    expect(await c.sendPhoto(photo, ''), isTrue);
    repo.failure = const ApiException('Không gửi được');
    expect(await c.send('Lần nữa'), isFalse);
    expect(c.actionError, 'Không gửi được');
    c.dispose();
  });

  test('chat: lượt tự tải lại bị lỗi không làm mất màn hình', () async {
    final repo = FakeSupportRepository();
    final c = SupportChatController(repo, 3);
    await c.load();
    repo.failure = const ApiException('Mất mạng');
    await c.load(silent: true);
    expect(c.error, isEmpty);
    expect(c.data, isNotNull);
    await c.load();
    expect(c.error, 'Mất mạng');
    c.dispose();
  });

  test('hỏi mới: hồ sơ đầu tiên được chọn sẵn, gửi kèm hồ sơ', () async {
    final repo = FakeSupportRepository();
    final c = SupportAskController(repo, topic: 'ho_so');
    await c.loadHouses();
    expect(c.houseId, 1176);
    expect(await c.submit(''), isNull);
    expect(c.error, 'Nhập câu hỏi.');
    expect((await c.submit('Vì sao chưa duyệt?'))?.thread.id, 3);
    expect(repo.created, (
      topic: 'ho_so',
      text: 'Vì sao chưa duyệt?',
      houseId: 1176,
    ));
    c.dispose();
  });

  test('hỏi mới chủ đề khác không tải hồ sơ, không gửi hồ sơ', () async {
    final repo = FakeSupportRepository();
    final c = SupportAskController(repo, topic: 'tien', houseId: 5);
    await c.loadHouses();
    expect(repo.calls, isEmpty);
    await c.submit('Bao giờ?');
    expect(repo.created?.houseId, isNull);
    c.dispose();
  });

  test('chưa xem: mỗi tin mới chỉ báo một lần', () async {
    final latest = SupportThread.fromJson(
      threadJson(unread: 1, lastSender: 'staff'),
    );
    final repo = FakeSupportRepository(
      unreadValue: SupportUnread(count: 1, latest: latest),
    );
    final c = SupportUnreadController(repo);
    await c.refresh();
    expect(c.hasUnread, isTrue);
    expect(c.takeNotice()?.id, 3);
    expect(c.takeNotice(), isNull);
    repo.unreadValue = SupportUnread(
      count: 1,
      latest: SupportThread.fromJson(
        threadJson(unread: 1, lastAt: '2026-12-20T10:00:00+07:00'),
      ),
    );
    await c.refresh();
    expect(c.takeNotice()?.id, 3);
    repo.failure = const ApiException('Mất mạng');
    await c.refresh();
    expect(c.count, 1);
    expect(c.error, 'Mất mạng');
    c.dispose();
  });
}
