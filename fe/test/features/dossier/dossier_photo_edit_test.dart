import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

final DateTime _sent = DateTime.utc(2026, 12, 15, 3);
final DateTime _until = _sent.add(const Duration(hours: 1));

Map<String, Object?> _pending({String? until}) =>
    detailJson(status: 'cho_duyet', editable: false, editUntil: until);

void main() {
  group('edit_until', () {
    test('đọc giờ RFC 3339 về UTC', () {
      final detail = DossierDetailModel.fromJson(
        _pending(until: '2026-12-15T11:00:00+07:00'),
      );
      expect(detail.editUntil, _until);
      expect(detail.editUntil?.isUtc, isTrue);
    });

    test('null hoặc máy chủ cũ không gửi: không có hạn sửa', () {
      expect(DossierDetailModel.fromJson(_pending()).editUntil, isNull);
      final old = _pending()..remove('edit_until');
      expect(DossierDetailModel.fromJson(old).editUntil, isNull);
    });
  });

  group('sửa ảnh sau khi gửi', () {
    late DateTime now;
    late FakeDossierRepository repository;
    late DossierDetailController controller;

    setUp(() {
      now = _sent.add(const Duration(minutes: 10));
      repository = FakeDossierRepository()
        ..detailData = () => _pending(until: _until.toIso8601String());
      controller = DossierDetailController(repository, 12, clock: () => now);
    });

    tearDown(() => controller.dispose());

    test('còn hạn: bấm Sửa ảnh mới thêm / xoá được', () async {
      await controller.load();
      expect(controller.photoEditUntil, _until);
      expect(controller.mediaEditable, isFalse);
      expect(controller.startPhotoEdit(), isTrue);
      expect(controller.mediaEditable, isTrue);
      controller.stopPhotoEdit();
      expect(controller.mediaEditable, isFalse);
    });

    test('hết hạn theo giờ máy: không mở được', () async {
      await controller.load();
      now = _until;
      expect(controller.photoEditUntil, isNull);
      expect(controller.startPhotoEdit(), isFalse);
      expect(controller.mediaEditable, isFalse);
    });

    test('hồ sơ nháp: sửa được như cũ, không cần bấm', () async {
      repository.detailData = detailJson;
      await controller.load();
      expect(controller.photoEditUntil, isNull);
      expect(controller.mediaEditable, isTrue);
    });

    test('hẹn giờ khoá đúng lúc hết hạn và báo khi đang sửa', () async {
      var locked = 0;
      controller.onPhotoEditLocked = () => locked++;
      now = _until.subtract(const Duration(milliseconds: 50));
      await controller.load();
      controller.startPhotoEdit();
      expect(controller.mediaEditable, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(controller.editingPhotos, isFalse);
      expect(controller.photoEditUntil, isNull);
      expect(controller.mediaEditable, isFalse);
      expect(locked, 1);
    });

    test('máy chủ chặn (403): tải lại, tắt sửa ảnh, giữ câu lỗi', () async {
      await controller.load();
      controller.startPhotoEdit();
      repository
        ..nextError = const ApiException(
          'Hồ sơ đã gửi quá 1 tiếng, không sửa ảnh được nữa.',
          status: 403,
        )
        ..detailData = _pending;
      expect(await controller.deletePhoto(101), isFalse);
      expect(repository.calls, ['detail', 'deletePhoto 101', 'detail']);
      expect(controller.editingPhotos, isFalse);
      expect(controller.mediaEditable, isFalse);
      expect(controller.error, contains('quá 1 tiếng'));
    });
  });
}
