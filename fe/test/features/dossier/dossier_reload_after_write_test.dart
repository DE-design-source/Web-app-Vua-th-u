import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

/// Ghi xong rồi tải lại hồ sơ lỗi mạng.
class _ReloadFails extends FakeDossierRepository {
  bool failDetail = false;

  @override
  Future<DossierDetailModel> detail(int id) async {
    if (failDetail) throw const ApiException.network();
    return super.detail(id);
  }
}

const _fields = DossierFields(
  address: '12 Lê Lợi',
  contractorName: 'Cty A',
  contractorPhone: '0905000000',
  floors: 3,
  stage: 'Hoàn thiện',
  kind: 'nha_pho',
);

void main() {
  group('xoá / thêm video xong mà tải lại lỗi: vẫn là thành công', () {
    late _ReloadFails repository;
    late DossierDetailController controller;

    setUp(() async {
      repository = _ReloadFails();
      controller = DossierDetailController(repository, 12);
      await controller.load();
      repository.failDetail = true;
    });

    tearDown(() => controller.dispose());

    test('xoá ảnh', () async {
      expect(await controller.deletePhoto(3), isTrue);
      expect(controller.error, isEmpty);
      expect(controller.changed, isTrue);
      expect(
        controller.notice,
        'Đã xong, chưa tải lại được, kéo xuống để làm mới.',
      );
    });

    test('xoá video', () async {
      expect(await controller.deleteVideo(5), isTrue);
      expect(controller.error, isEmpty);
      expect(controller.changed, isTrue);
      expect(controller.notice, DossierDetailController.reloadLaterNotice);
    });

    test('thêm video', () async {
      final file = UploadFile(name: 'v.mp4', bytes: Uint8List(1));
      expect(await controller.addVideo(file), isTrue);
      expect(controller.error, isEmpty);
      expect(controller.changed, isTrue);
      expect(controller.notice, DossierDetailController.reloadLaterNotice);
    });
  });

  test('tải lại được thì không có câu nhắc', () async {
    final controller = DossierDetailController(_ReloadFails(), 12);
    await controller.load();
    expect(await controller.deletePhoto(3), isTrue);
    expect(controller.notice, isEmpty);
  });

  test(
    'gửi duyệt xong mà tải lại lỗi: báo thành công, nhắc kéo làm mới',
    () async {
      final server = signedInServer()
        ..on('PUT /houses/12', {'message': 'Đã gửi.', 'submitted': true});
      final controller = DossierDetailController(
        ApiDossierRepository(server.client()),
        12,
      );
      await controller.load();
      server.fail('GET /houses/12', 503, error('Máy chủ bận.'));
      expect(await controller.submit(_fields), isTrue);
      expect(controller.error, isEmpty);
      expect(controller.changed, isTrue);
      expect(controller.notice, DossierDetailController.reloadLaterNotice);
    },
  );

  test('gửi duyệt bị máy chủ từ chối: vẫn báo lỗi như cũ', () async {
    final server = signedInServer()
      ..fail('PUT /houses/12', 409, error('Hồ sơ đang được duyệt.'));
    final controller = DossierDetailController(
      ApiDossierRepository(server.client()),
      12,
    );
    await controller.load();
    expect(await controller.submit(_fields), isFalse);
    expect(controller.error, 'Hồ sơ đang được duyệt.');
    expect(controller.notice, isEmpty);
  });
}
