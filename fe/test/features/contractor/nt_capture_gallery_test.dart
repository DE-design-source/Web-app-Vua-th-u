import 'dart:typed_data';

import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_gallery.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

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
}
