import 'dart:convert';
import 'dart:typed_data';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../support/fakes.dart';
import 'fake_appraisal_repository.dart';

void main() {
  test('danh sách: gửi q và page, đọc rows/found/pages', () async {
    final queries = <Map<String, String>>[];
    final server = FakeServer()
      ..routes['GET /sale/projects'] = (request) {
        queries.add(request.url.queryParameters);
        return (
          200,
          ok({
            'rows': [saleProjectJson(id: 31)],
            'found': 31,
            'page': 2,
            'pages': 2,
          }),
        );
      };
    final repo = ApiAppraisalRepository(server.client());

    final page = await repo.projects(query: ' Lê Lợi ', page: 2);
    await repo.projects();

    expect(queries, [
      {'q': 'Lê Lợi', 'page': '2'},
      <String, String>{},
    ]);
    expect(page.items.single.id, 31);
    expect(page.hasMore, isFalse);
  });

  test('quét quanh tôi: gửi lat, lng, r, phieu; đọc dist', () async {
    final queries = <Map<String, String>>[];
    final server = FakeServer()
      ..routes['GET /sale/projects'] = (request) {
        queries.add(request.url.queryParameters);
        return (
          200,
          ok({
            'rows': [
              {...saleProjectJson(id: 7), 'dist': 640},
            ],
            'found': 1,
            'page': 1,
            'pages': 1,
          }),
        );
      };
    final repo = ApiAppraisalRepository(server.client());

    final page = await repo.nearby(lat: 16.05, lng: 108.2, radius: 1000);
    await repo.nearby(
      lat: 16.05,
      lng: 108.2,
      radius: 500,
      filter: AppraisalScoreFilter.todo,
    );

    expect(queries, [
      {'lat': '16.05', 'lng': '108.2', 'r': '1000'},
      {'lat': '16.05', 'lng': '108.2', 'r': '500', 'phieu': 'chua'},
    ]);
    expect(page.items.single.id, 7);
    expect(page.items.single.dist, 640);
  });

  test('CTV chưa được bật thẩm định: 403 thành ApiException', () async {
    final server = FakeServer()
      ..fail('GET /sale/projects', 403, error('Bạn không có quyền.'));
    final repo = ApiAppraisalRepository(server.client());

    await expectLater(
      repo.projects(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.status, 'status', 403)
            .having((e) => e.message, 'message', 'Bạn không có quyền.'),
      ),
    );
  });

  test('chi tiết và phiếu của mình', () async {
    final server = FakeServer()
      ..on('GET /sale/projects/12', {
        ...saleProjectJson(),
        'photo_list': [
          {'id': 101, 'time': '2026-12-10 08:30', 'lat': null, 'lng': null},
        ],
      })
      ..on('GET /houses/12/appraisal', appraisalJson(scores: {'mep': 1}));
    final repo = ApiAppraisalRepository(server.client());

    final detail = await repo.project(12);
    final sheet = await repo.appraisal(12);
    expect(detail.photos.single.id, 101);
    expect(sheet.criteria, hasLength(3));
    expect(sheet.scores, isEmpty, reason: 'mep không có trong criteria');
  });

  test('lưu: PUT scores + note, đọc {message, appraisal}', () async {
    Object? body;
    final server = FakeServer()
      ..routes['PUT /houses/12/appraisal'] = (request) {
        body = jsonDecode(request.body);
        return (
          200,
          ok({
            'message': 'Đã lưu thẩm định.',
            'appraisal': appraisalJson(
              scores: {'ve_sinh': 4},
              note: 'Tốt',
              updatedAt: '2026-12-16T10:00:00+07:00',
            ),
          }),
        );
      };
    final repo = ApiAppraisalRepository(server.client());

    final saved = await repo.save(
      12,
      scores: {'ve_sinh': 4, 'be_tong': 0},
      note: 'Tốt',
    );
    expect(body, {
      'scores': {'ve_sinh': 4, 'be_tong': 0},
      'note': 'Tốt',
    });
    expect(saved.message, 'Đã lưu thẩm định.');
    expect(saved.appraisal.scores, {'ve_sinh': 4});
    expect(saved.appraisal.isSaved, isTrue);
  });

  test('đường dẫn ảnh theo cỡ', () {
    final repo = ApiAppraisalRepository(FakeServer().client());
    expect(
      repo.photoUrl(5, size: AppraisalPhotoSize.thumb),
      'http://test/api/v1/photos/5?size=thumb',
    );
    expect(repo.photoUrl(5), 'http://test/api/v1/photos/5');
  });

  test('chép lời: gửi nguyên ghi âm kèm kiểu, đọc text', () async {
    http.Request? sent;
    final server = FakeServer()
      ..routes['POST /appraisal/transcribe'] = (request) {
        sent = request;
        return (200, ok({'text': ' Tường nứt chân cột \n'}));
      };
    final repo = ApiAppraisalRepository(server.client());

    final text = await repo.transcribe(
      Uint8List.fromList([1, 2, 3]),
      'audio/aac',
    );

    expect(text, 'Tường nứt chân cột');
    expect(sent?.headers['content-type'], startsWith('audio/aac'));
    expect(sent?.bodyBytes, [1, 2, 3]);
  });

  test('chép lời: máy chủ chưa bật AI thì báo câu của máy chủ', () async {
    final server = FakeServer()
      ..fail(
        'POST /appraisal/transcribe',
        503,
        error('Chưa bật AI chép lời ghi âm.'),
      );
    final repo = ApiAppraisalRepository(server.client());

    await expectLater(
      repo.transcribe(Uint8List.fromList([1]), 'audio/aac'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Chưa bật AI chép lời ghi âm.',
        ),
      ),
    );
  });
}
