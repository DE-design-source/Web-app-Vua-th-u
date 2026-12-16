import 'dart:convert';
import 'dart:typed_data';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

const _fields = DossierFields(
  address: '12 Lê Lợi',
  contractorName: 'Cty A',
  contractorPhone: '0905000000',
  floors: 3,
  stage: 'Hoàn thiện',
  kind: 'nha_pho',
);

void main() {
  test('trang hồ sơ: gửi mã mục lọc của máy chủ, đọc hồ sơ', () async {
    final server = signedInServer();
    String? tab;
    server.routes['GET /ctv/home'] = (request) {
      tab = request.url.queryParameters['tab'];
      return (200, ok(homeJson()));
    };
    final home = await ApiDossierRepository(server.client()).home('todo');
    expect(tab, 'can_lam');
    expect(home.items.single.status, 'draft');
    expect(home.summary.tabs.map((t) => t.key), ['', 'todo']);
  });

  test('chi tiết: ô AI, giờ chụp, video có chữ ký', () async {
    final server = signedInServer()
      ..on('GET /houses/12', {
        ...detailJson(),
        'ai_fields': ['address', 'contractor_name'],
        'videos': [
          {'id': 5, 'size': 10, 'src': '/api/v1/videos/5?e=1&s=x'},
        ],
      });
    final detail = await ApiDossierRepository(server.client()).detail(12);
    expect(detail.aiFields, {'address', 'contractorName'});
    expect(detail.photos.single.takenAt, DateTime.utc(2026, 12, 1, 2));
    expect(detail.videos.single.url, '/api/v1/videos/5?e=1&s=x');
  });

  test('lưu nháp: PUT kèm submit false rồi tải lại chi tiết', () async {
    final server = signedInServer();
    Map<String, dynamic>? body;
    server.routes['PUT /houses/12'] = (request) {
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return (200, ok({'message': 'Đã lưu nháp.', 'submitted': false}));
    };
    await ApiDossierRepository(server.client()).save(12, _fields);
    expect(body, {
      'address': '12 Lê Lợi',
      'contractor_name': 'Cty A',
      'contractor_phone': '0905000000',
      'floors': 3,
      'stage': 'Hoàn thiện',
      'kind': 'nha_pho',
      'submit': false,
    });
    expect(server.calls.last, 'GET /houses/12');
  });

  test(
    'lưu có bản đã tải: chỉ gửi ô đã đổi, ô khác để máy chủ giữ (AI vừa điền)',
    () async {
      final server = signedInServer();
      Map<String, dynamic>? body;
      server.routes['PUT /houses/12'] = (request) {
        body = jsonDecode(request.body) as Map<String, dynamic>;
        return (200, ok({'message': 'Đã lưu nháp.', 'submitted': false}));
      };
      const base = DossierFields(
        address: '',
        contractorName: 'Cty A',
        contractorPhone: '0905000000',
        floors: 3,
        stage: 'Hoàn thiện',
        kind: 'nha_pho',
      );
      await ApiDossierRepository(server.client()).save(12, _fields, base: base);
      expect(body, {'address': '12 Lê Lợi', 'submit': false});
    },
  );

  test('gửi duyệt: PUT kèm loại công trình, số tầng và submit true', () async {
    final server = signedInServer();
    Map<String, dynamic>? body;
    server.routes['PUT /houses/12'] = (request) {
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return (200, ok({'message': 'Đã gửi.', 'submitted': true}));
    };
    await ApiDossierRepository(server.client()).submit(12, _fields);
    expect(body?['kind'], 'nha_pho');
    expect(body?['floors'], 3);
    expect(body?['submit'], isTrue);
  });

  test(
    'chi tiết: đọc loại công trình; máy chủ cũ không gửi thì rỗng',
    () async {
      final server = signedInServer()
        ..on('GET /houses/12', detailJson(kind: 'biet_thu', floors: 4));
      final repo = ApiDossierRepository(server.client());
      final detail = await repo.detail(12);
      expect(detail.fields.kind, 'biet_thu');
      expect(detail.fields.floors, 4);
      expect(detail.fields.toJson()['kind'], 'biet_thu');

      final old = detailJson();
      (old['house']! as Map<String, Object?>).remove('kind');
      server.on('GET /houses/12', old);
      expect((await repo.detail(12)).fields.kind, '');
    },
  );

  test('gửi duyệt chưa đủ điều kiện: báo đúng câu của máy chủ', () async {
    final server = signedInServer()
      ..on('PUT /houses/12', {
        'message': 'Chưa gửi được: thiếu SĐT nhà thầu.',
        'submitted': false,
      });
    await expectLater(
      ApiDossierRepository(server.client()).submit(12, _fields),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Chưa gửi được: thiếu SĐT nhà thầu.',
        ),
      ),
    );
  });

  test(
    'tạo hồ sơ: meta theo giờ VN, không ảnh nào đạt thì không có mã',
    () async {
      final server = signedInServer();
      String? meta;
      server.routes['POST /houses'] = (request) {
        meta = utf8.decode(request.bodyBytes);
        return (
          200,
          ok({
            'message': 'Không ảnh nào được nhận, xem lý do bên dưới.',
            'messages': ['Ảnh 1: ảnh cũ'],
            'house_id': null,
            'added': 0,
          }),
        );
      };
      final result = await ApiDossierRepository(server.client()).create([
        ShotModel(
          name: 'a.jpg',
          bytes: Uint8List(1),
          takenAt: DateTime.utc(2026, 12, 1, 2),
          position: const DevicePosition(lat: 16.05, lng: 108.2, accuracy: 6),
          address: 'Hải Châu, Đà Nẵng',
        ),
      ]);
      expect(result.dossierId, isNull);
      expect(result.messages, ['Ảnh 1: ảnh cũ']);
      expect(meta, contains('"t":"2026-12-01 09:00"'));
      expect(meta, contains('"addr":"Hải Châu, Đà Nẵng"'));
    },
  );

  test('đổi toạ độ thành địa chỉ', () async {
    final address = await ApiDossierRepository(signedInServer().client())
        .geocode(16.05, 108.2);
    expect(address, '12 Lê Lợi, Hải Châu, Đà Nẵng');
  });

  test('ảnh cho thẻ, lưới: bản 640px (size=card); xem lớn: bản đầy đủ', () {
    final repo = ApiDossierRepository(signedInServer().client());
    expect(repo.photoUrl(5, card: true), endsWith('/photos/5?size=card'));
    expect(repo.photoUrl(5), endsWith('/photos/5'));
  });
}
