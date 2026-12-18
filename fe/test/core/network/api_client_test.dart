import 'dart:typed_data';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  test('đọc data trong phong bì success', () async {
    final server = FakeServer()..on('GET /ctv/home', homeJson());
    final result = await server.client().get('/ctv/home');
    expect((result.map['rows'] as List).length, 1);
  });

  test('đổi lỗi máy chủ thành ApiException giữ nguyên câu báo', () async {
    final server = FakeServer()
      ..fail(
        'PUT /me/bank',
        400,
        error('Chưa lưu: cần đủ ngân hàng, số tài khoản và tên chủ tài khoản.'),
      );
    await expectLater(
      server.client().put('/me/bank', {}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'invalid')
            .having((e) => e.status, 'status', 400)
            .having((e) => e.message, 'message', startsWith('Chưa lưu')),
      ),
    );
  });

  test('success false dù mã 200 vẫn là lỗi', () async {
    final server = FakeServer()
      ..routes['GET /me'] = (_) => (200, error('Có lỗi'));
    await expectLater(
      server.client().get('/me'),
      throwsA(
        isA<ApiException>().having((e) => e.message, 'message', 'Có lỗi'),
      ),
    );
  });

  test('401 khi đang đăng nhập thì báo hết phiên', () async {
    final server = FakeServer()..fail('GET /me', 401, error('Hết phiên'));
    var expired = 0;
    final api = server.client()..onUnauthorized = () => expired++;
    await expectLater(api.get('/me'), throwsA(isA<ApiException>()));
    expect(expired, 0);
    api.token = 'abc';
    await expectLater(api.get('/me'), throwsA(isA<ApiException>()));
    expect(expired, 1);
  });

  test('đọc nội dung thô và JSON không có phong bì', () async {
    final server = FakeServer();
    server.routes['GET /geo/divisions'] = (_) => (200, [1, 2]);
    server.routes['GET /nt/logo'] = (_) => (200, 'ab');
    final api = server.client();
    expect(await api.getJson('/geo/divisions'), [1, 2]);
    expect(await api.getBytes('/nt/logo'), '"ab"'.codeUnits);
    server.fail('GET /nt/logo', 404, error('Chưa có logo.'));
    await expectLater(
      api.getBytes('/nt/logo'),
      throwsA(isA<ApiException>().having((e) => e.status, 'status', 404)),
    );
  });

  test('tải file lên với tên phần tuỳ chọn', () async {
    final server = FakeServer();
    var body = '';
    server.routes['POST /nt/logo'] = (request) {
      body = request.body;
      return (200, ok(null));
    };
    await server.client().upload('/nt/logo', [
      UploadFile(name: 'logo.png', bytes: Uint8List.fromList([1])),
    ], field: 'file');
    expect(body, contains('name="file"; filename="logo.png"'));
  });

  test('dữ liệu sai kiểu không làm sập app', () async {
    final server = FakeServer()..on('GET /me', [1, 2]);
    final result = await server.client().get('/me');
    expect(() => result.map, throwsA(isA<ApiException>()));
  });

  test('giờ chờ tải lên tăng theo dung lượng, có trần', () {
    const mb = 1024 * 1024;
    expect(ApiClient.uploadTimeout(500 * 1024), const Duration(minutes: 3));
    expect(
      ApiClient.uploadTimeout(30 * mb),
      greaterThan(const Duration(minutes: 8)),
    );
    expect(ApiClient.uploadTimeout(200 * mb), const Duration(minutes: 20));
  });

  test('ô Thẩm định viên gửi X-App-Role, ô Cộng tác viên thì không', () {
    final client = FakeServer().client()..token = 't';
    expect(client.authHeaders.containsKey('X-App-Role'), isFalse);
    client.appRole = 'thamdinh';
    expect(client.authHeaders['X-App-Role'], 'thamdinh');
    client.token = null;
    expect(client.authHeaders, isEmpty);
  });
}
