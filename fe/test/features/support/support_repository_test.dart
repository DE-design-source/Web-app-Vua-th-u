import 'dart:convert';
import 'dart:typed_data';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/features/support/support_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../support/fakes.dart';
import 'support_json.dart';

void main() {
  late FakeServer server;
  late ApiSupportRepository repo;
  http.Request? last;

  void capture(String key, Object? data, {int status = 200}) =>
      server.routes[key] = (request) {
        last = request;
        return (status, ok(data));
      };

  setUp(() {
    server = FakeServer();
    repo = ApiSupportRepository(server.client()..token = 'tk');
    last = null;
  });

  test('danh sách có tìm; máy chủ trả null là rỗng', () async {
    capture('GET /support/threads', [threadJson()]);
    expect((await repo.threads(query: ' tiền ')).single.id, 3);
    expect(last?.url.queryParameters, {'q': 'tiền'});
    server.on('GET /support/threads', null);
    expect(await repo.threads(), isEmpty);
  });

  test('hỏi mới gửi chủ đề, hồ sơ, câu hỏi', () async {
    capture('POST /support/threads', conversationJson(), status: 201);
    final c = await repo.create(topic: 'ho_so', text: 'Vì sao?', houseId: 12);
    expect(c.thread.id, 3);
    expect(jsonDecode(last?.body ?? ''), {
      'topic': 'ho_so',
      'text': 'Vì sao?',
      'house_id': 12,
    });
    await repo.create(topic: 'tien', text: 'Bao giờ?');
    expect(jsonDecode(last?.body ?? ''), {'topic': 'tien', 'text': 'Bao giờ?'});
  });

  test('mở, gửi tin, đánh giá, mở lại, chưa xem, hồ sơ', () async {
    server.on('GET /support/threads/3', conversationJson());
    expect((await repo.open(3)).messages, hasLength(2));
    capture('POST /support/threads/3/messages', messageJson(id: 12));
    expect((await repo.send(3, 'Chào')).id, 12);
    expect(jsonDecode(last?.body ?? ''), {'text': 'Chào'});
    capture('POST /support/threads/3/rate', {'message': 'Đã gửi đánh giá.'});
    await repo.rate(3, 2, 'ổn');
    expect(jsonDecode(last?.body ?? ''), {'rating': 2, 'note': 'ổn'});
    server.on('POST /support/threads/3/reopen', {'message': 'ok'});
    await repo.reopen(3);
    server.on('GET /support/unread', {'count': 1, 'latest': threadJson()});
    expect((await repo.unread()).count, 1);
    server.on('GET /support/houses', [houseJson()]);
    expect((await repo.houses()).single.code, 'HS-01176');
  });

  test('gửi ảnh bằng multipart, ô "photo"', () async {
    String? type;
    server.routes['POST /support/threads/3/messages'] = (request) {
      type = request.headers['content-type'];
      return (201, ok(messageJson(id: 13, photo: true)));
    };
    final m = await repo.sendPhoto(
      3,
      UploadFile(name: 'a.jpg', bytes: Uint8List.fromList([1, 2])),
      'xem ảnh',
    );
    expect(m.hasPhoto, isTrue);
    expect(type, startsWith('multipart/form-data'));
  });

  test('ảnh của tin tải kèm header đăng nhập', () {
    final source = repo.photo(13);
    expect(source.url, 'http://test/api/v1/support/messages/13/photo?small=1');
    expect(source.headers['Authorization'], 'Bearer tk');
  });
}
