import 'dart:typed_data';

import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/capture_pick.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

XFile _file(int i) =>
    XFile.fromData(Uint8List.fromList([i]), path: 'thu-vien-$i.jpg');

void main() {
  test(
    'thẩm định viên chọn ảnh từ máy: thêm ngay, không nhờ AI kiểm, kèm vị trí',
    () async {
      final repository = FakeDossierRepository();
      final c = CaptureController(
        repository: repository,
        location: const FakeLocationService(),
        maxPhotos: 3,
        minPhotos: 1,
      );
      addTearDown(c.dispose);
      await c.locate();
      int? asked;

      final problem = await pickCaptureShots(
        c,
        pick: (room) async {
          asked = room;
          return [_file(1), _file(2), _file(3), _file(4)];
        },
      );

      expect(asked, 3);
      expect(c.shots.map((s) => s.name), [
        'thu-vien-1.jpg',
        'thu-vien-2.jpg',
        'thu-vien-3.jpg',
      ]);
      expect(c.shots.first.takenAt, isNull);
      expect(c.shots.first.position, c.place.position);
      expect(problem, 'Chỉ thêm được 3 ảnh nữa.');
      expect(repository.calls, isEmpty);

      final full = await pickCaptureShots(c, pick: (_) async => [_file(5)]);
      expect(full, 'Đã đủ 3 ảnh, ảnh chọn không được thêm.');
    },
  );

  test('bỏ AI kiểm từng ảnh lúc chụp (30/12/2026): mặc định tắt', () {
    final c = CaptureController(
      repository: FakeDossierRepository(),
      location: const FakeLocationService(),
      maxPhotos: 3,
      minPhotos: 1,
    );
    addTearDown(c.dispose);
    expect(c.checkPhotos, isFalse);
  });

  test(
    'chụp từ trang thẩm định công trình: tạo hồ sơ kèm mã công trình',
    () async {
      final repository = FakeDossierRepository();
      final c = CaptureController(
        repository: repository,
        location: const FakeLocationService(),
        maxPhotos: 3,
        minPhotos: 1,
        appraisedHouse: 7,
      );
      addTearDown(c.dispose);
      await c.locate();
      await pickCaptureShots(c, pick: (_) async => [_file(1)]);
      expect(await c.upload(), isTrue);
      expect(repository.appraisedHouses, [7]);
    },
  );
}
