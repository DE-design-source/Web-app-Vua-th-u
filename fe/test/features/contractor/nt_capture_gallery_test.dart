import 'dart:typed_data';

import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_gallery.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import '../../support/exif_jpeg.dart';
import '../../support/fakes.dart';
import 'fake_contractor_repository.dart';
import 'fake_contractor_settings_store.dart';
import 'fake_gallery_saver.dart';

void main() {
  test(
    'nhà thầu chọn ảnh từ máy: vào nhật ký, không lưu lại vào máy',
    () async {
      final gallery = FakeGallerySaver();
      final c = ContractorCaptureController(
        repository: FakeContractorRepository(),
        location: const FakeLocationService(),
        settings: FakeContractorSettingsStore(),
        gallery: gallery,
      );
      addTearDown(c.dispose);
      await c.locate();

      final problem = await ntAddGalleryShots(
        c,
        pick: (_) async => [
          XFile.fromData(Uint8List.fromList([1]), path: 'a.jpg'),
          XFile.fromData(Uint8List.fromList([2]), path: 'b.jpg'),
        ],
      );

      expect(problem, isEmpty);
      expect(c.shots.map((s) => s.name), ['a.jpg', 'b.jpg']);
      expect(c.shots.every((s) => s.saved), isTrue);
      expect(c.shots.first.lat, c.position?.lat);
      expect(await c.saveShots(), isEmpty);
      expect(gallery.saved, isEmpty);
    },
  );

  test('ảnh chọn từ máy có toạ độ: dùng toạ độ và địa chỉ của ảnh, không phải chỗ đang đứng', () async {
    final repo = FakeContractorRepository()
      ..address = '120 Nguyễn Đình Chiểu, TP. Hồ Chí Minh';
    final c = ContractorCaptureController(
      repository: repo,
      location: const FakeLocationService(),
      settings: FakeContractorSettingsStore(),
      gallery: FakeGallerySaver(),
    );
    addTearDown(c.dispose);
    await c.locate();
    final here = c.address;
    await ntAddGalleryShots(
      c,
      pick: (_) async => [
        XFile.fromData(exifJpeg(), path: 'a.jpg'),
        XFile.fromData(exifJpeg(), path: 'b.jpg'),
        XFile.fromData(Uint8List.fromList([3]), path: 'c.jpg'),
      ],
      shrink: (b) async => b,
    );
    final [a, b, plain] = c.shots;
    expect(a.lat, closeTo(10.775, 1e-6));
    expect(a.lng, closeTo(106.69, 1e-6));
    expect(a.address, '120 Nguyễn Đình Chiểu, TP. Hồ Chí Minh');
    expect(b.address, a.address);
    expect(repo.calls.where((x) => x == 'geocode'), hasLength(2));
    expect(plain.lat, c.position?.lat);
    expect(plain.address, here);
  });
}
