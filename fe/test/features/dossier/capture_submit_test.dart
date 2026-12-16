import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/device/capture_location.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

/// Tra địa chỉ chậm khi có [gate].
class _SlowGeocode extends FakeDossierRepository {
  Completer<void>? gate;

  @override
  Future<String> geocode(double lat, double lng) async {
    await gate?.future;
    return super.geocode(lat, lng);
  }
}

const CapturePlace _far = (
  position: DevicePosition(lat: 21.02, lng: 105.85, accuracy: 8),
  address: '',
);

CaptureController _capture(FakeDossierRepository repository) =>
    CaptureController(
      repository: repository,
      location: const FakeLocationService(),
      maxPhotos: 20,
      minPhotos: 5,
      maxVideos: 5,
    );

void main() {
  test('chụp thêm trong lúc điền địa chỉ: ảnh mới không bị mất', () async {
    final repository = _SlowGeocode();
    final controller = _capture(repository);
    await controller.locate();
    expect(controller.address, isNotEmpty);
    final gate = repository.gate = Completer<void>();
    controller.addShot('a.jpg', Uint8List(1), DateTime.utc(2026, 12), at: _far);

    final filling = controller.refreshAddress();
    controller.addShot('b.jpg', Uint8List(1), DateTime.utc(2026, 12), at: _far);
    gate.complete();
    await filling;

    expect(controller.shots.map((s) => s.name), ['a.jpg', 'b.jpg']);
    expect(controller.shots.first.address, '12 Lê Lợi, Hải Châu, Đà Nẵng');
  });

  test(
    'bấm Xong: bận từ lúc bấm tới khi xong, bấm lần nữa không gửi lại',
    () async {
      final repository = FakeDossierRepository();
      final controller = _capture(repository)
        ..addShot('a.jpg', Uint8List(1), DateTime.utc(2026, 12));
      final signIn = Completer<bool>();

      final first = controller.submit(() => signIn.future);
      expect(controller.busy, isTrue);
      expect(await controller.submit(), isFalse);

      signIn.complete(true);
      expect(await first, isTrue);
      expect(controller.busy, isFalse);
      expect(
        repository.calls.where((c) => c.startsWith('create')),
        hasLength(1),
      );
    },
  );
}
