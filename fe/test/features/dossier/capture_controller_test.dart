import 'dart:typed_data';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:buildmap/features/dossier/photo_similarity.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

CaptureController _capture(
  FakeDossierRepository repository, {
  int maxVideos = 5,
  int? dossierId,
}) => CaptureController(
  repository: repository,
  location: const FakeLocationService(),
  maxPhotos: 20,
  minPhotos: 5,
  maxVideos: maxVideos,
  dossierId: dossierId,
);

List<ShotModel> _shots(int count) => [
  for (var i = 0; i < count; i++)
    ShotModel(name: '$i.jpg', bytes: Uint8List.fromList([i])),
];

final Uint8List _bytes = Uint8List.fromList([1]);

UploadFile _video(String name) =>
    UploadFile(name: name, bytes: Uint8List.fromList([1, 2, 3]));

void main() {
  test('khách vừa đăng nhập: lấy lại địa chỉ, điền cho ảnh chụp', () async {
    final repository = FakeDossierRepository()
      ..geocodeError = const ApiException('Chưa đăng nhập', status: 401);
    final controller = _capture(repository);
    await controller.locate();
    expect(controller.address, isEmpty);
    controller.addShot('a.png', _bytes, DateTime.utc(2026, 12, 5));
    controller.addPicked(_shots(1));
    repository.geocodeError = null;
    await controller.refreshAddress();
    const address = '12 Lê Lợi, Hải Châu, Đà Nẵng';
    expect(controller.address, address);
    expect(controller.shots.first.address, address);
    expect(controller.shots.first.metaJson()['addr'], address);
    expect(controller.shots.last.address, isEmpty);
  });

  test('đếm n/min ảnh, kèm số video khi có', () {
    final controller = _capture(FakeDossierRepository());
    expect(controller.countLabel, '0/5 ảnh');
    expect(controller.hasMedia, isFalse);
    controller.addPicked(_shots(2));
    expect(controller.countLabel, '2/5 ảnh');
    controller.addVideo(_video('a.mp4'));
    expect(controller.countLabel, '2/5 ảnh · 1 video');
    expect(controller.hasMedia, isTrue);
    expect(controller.enough, isFalse);
  });

  test('đủ số ảnh tối thiểu: thêm dấu ✓', () {
    final controller = _capture(FakeDossierRepository());
    controller.addPicked(_shots(5));
    expect(controller.enough, isTrue);
    expect(controller.countLabel, '5/5 ảnh ✓');
  });

  test('chặn ảnh chụp gần giống ảnh trước, nhận ảnh khác hẳn', () {
    final controller = _capture(FakeDossierRepository());
    final at = DateTime.utc(2026, 12, 5);
    final first = _print(seed: 1);
    // Cùng cảnh là chụp lặp; cảnh khác hẳn là ảnh khác.
    final near = _print(seed: 1);
    final other = _print(seed: 9);
    expect(controller.addShot('a.png', _bytes, at, fingerprint: first), '');
    expect(controller.addShot('b.png', _bytes, at, fingerprint: other), '');
    expect(
      controller.addShot('c.png', _bytes, at, fingerprint: near),
      'Ảnh này gần giống ảnh 01 vừa chụp, đổi góc chụp nhé.',
    );
    expect(controller.shots.map((s) => s.name), ['a.png', 'b.png']);
    expect(controller.addShot('d.png', _bytes, at), '');
    expect(controller.shots.length, 3);
    controller.removeAt(0);
    expect(controller.addShot('e.png', _bytes, at, fingerprint: near), '');
  });

  test('thêm, bỏ video và chặn quá giới hạn', () {
    final controller = _capture(FakeDossierRepository(), maxVideos: 2);
    expect(controller.addVideo(_video('a.mp4')), isEmpty);
    expect(controller.addVideo(_video('b.mp4')), isEmpty);
    expect(controller.videosFull, isTrue);
    expect(controller.addVideo(_video('c.mp4')), 'Tối đa 2 video.');
    expect(controller.videos.length, 2);
    controller.removeVideoAt(0);
    expect(controller.videos.single.name, 'b.mp4');
    final big = UploadFile(
      name: 'big.mp4',
      bytes: Uint8List(CaptureController.maxVideoBytes + 1),
    );
    expect(controller.addVideo(big), 'Video tối đa 100 MB.');
    expect(controller.videos.length, 1);
  });

  test('Xong: tải ảnh trước (tạo hồ sơ), sau đó từng video', () async {
    final repository = FakeDossierRepository();
    final controller = _capture(repository)
      ..addPicked(_shots(5))
      ..addVideo(_video('a.mp4'))
      ..addVideo(_video('b.mp4'));
    expect(await controller.upload(), isTrue);
    expect(repository.calls, ['create 4', 'add 1', 'addVideo', 'addVideo']);
    expect(repository.videoNames, ['a.mp4', 'b.mp4']);
    expect(controller.dossierId, 12);
    expect(controller.uploaded, 7);
    expect(controller.hasMedia, isFalse);
  });

  test('tạo hồ sơ hết giờ chờ: gửi lại cùng request_id để máy chủ trả hồ sơ đã tạo', () async {
    final repository = FakeDossierRepository()
      ..nextError = const ApiException.timeout();
    final controller = _capture(repository)..addPicked(_shots(2));
    expect(await controller.upload(), isFalse);
    expect(controller.shots, hasLength(2));
    expect(await controller.upload(), isTrue);
    expect(repository.calls, ['create 2', 'create 2']);
    expect(repository.createIds.toSet(), hasLength(1));
    expect(repository.createIds.first, isNotEmpty);
  });

  test('không ảnh nào được nhận thì không tải video', () async {
    final repository = FakeDossierRepository()..rejectAll = true;
    final controller = _capture(repository)
      ..addPicked(_shots(1))
      ..addVideo(_video('a.mp4'));
    expect(await controller.upload(), isFalse);
    expect(repository.calls, ['create 1']);
    expect(controller.error, contains('ảnh hỏng'));
    expect(controller.error, contains('Video chưa tải'));
    expect(controller.videos.length, 1);
  });

  test('chỉ có video, chưa có hồ sơ: không gửi gì, báo lỗi rõ', () async {
    final repository = FakeDossierRepository();
    final controller = _capture(repository)..addVideo(_video('a.mp4'));
    expect(await controller.upload(), isFalse);
    expect(repository.calls, isEmpty);
    expect(controller.error, contains('cần ít nhất 1 ảnh được nhận'));
  });

  test('hồ sơ có sẵn: tải video, lỗi thì giữ để thử lại', () async {
    final repository = FakeDossierRepository()
      ..nextError = const ApiException.network();
    final controller = _capture(repository, dossierId: 12)
      ..addVideo(_video('a.mp4'))
      ..addVideo(_video('b.mp4'));
    expect(await controller.upload(), isFalse);
    expect(controller.videos.length, 2);
    expect(controller.error, isNotEmpty);
    expect(await controller.upload(), isTrue);
    expect(repository.videoNames, ['a.mp4', 'b.mp4']);
    expect(controller.videos, isEmpty);
  });
}

/// Dấu ảnh của một cảnh giả 64x48: nền chuyển sáng và một khối đậm theo [seed].
Uint8List _print({required int seed}) {
  const w = 64;
  const h = 48;
  final rgba = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final block = (x + seed * 7) % w < 20 && (y + seed * 5) % h < 16;
      final v = block ? (seed * 40) % 256 : (x * 3 + y * seed) % 256;
      final i = (y * w + x) * 4;
      rgba
        ..[i] = v
        ..[i + 1] = v
        ..[i + 2] = v
        ..[i + 3] = 255;
    }
  }
  return photoFingerprintFromRgba(rgba, w, h);
}
