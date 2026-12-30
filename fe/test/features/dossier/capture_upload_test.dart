import 'dart:typed_data';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/dossier_model.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

/// Giống máy chủ: nhớ request_id, gửi lại thì trả hồ sơ đã tạo mà không nhận thêm ảnh.
class _Server extends FakeDossierRepository {
  final List<String> stored = [];
  final Set<String> _seen = {};

  /// Nhận xong nhưng app không nghe được trả lời (rớt mạng).
  int lostReplies = 0;
  Map<String, String> reject = {};
  int failAdds = 0;

  UploadResultModel _take(int id, List<ShotModel> shots) {
    final bad = shots.where((s) => reject.containsKey(s.name)).toList();
    stored.addAll(shots.where((s) => !bad.contains(s)).map((s) => s.name));
    return UploadResultModel(
      dossierId: id,
      added: shots.length - bad.length,
      messages: [for (final s in bad) '${s.name}: ${reject[s.name]}'],
    );
  }

  @override
  Future<UploadResultModel> create(
    List<ShotModel> shots, {
    String requestId = '',
    int? appraisedHouse,
  }) async {
    final result = _seen.add(requestId)
        ? _take(12, shots)
        : const UploadResultModel(
            dossierId: 12,
            added: 0,
            messages: [],
            message: 'Hồ sơ đã được tạo từ lần gửi trước.',
          );
    if (lostReplies > 0) {
      lostReplies--;
      throw const ApiException.timeout();
    }
    return result;
  }

  @override
  Future<UploadResultModel> addPhotos(int id, List<ShotModel> shots) async {
    if (failAdds > 0) {
      failAdds--;
      throw const ApiException.timeout();
    }
    return _take(id, shots);
  }
}

CaptureController _capture(_Server server, {int maxPhotos = 20}) =>
    CaptureController(
      repository: server,
      location: const FakeLocationService(),
      maxPhotos: maxPhotos,
      minPhotos: 5,
    );

List<ShotModel> _shots(int from, int to) => [
  for (var i = from; i <= to; i++)
    ShotModel(name: 'camera_$i.jpg', bytes: Uint8List.fromList([i])),
];

void main() {
  test('gửi lại sau khi rớt mạng: ảnh chụp thêm không bị mất', () async {
    final server = _Server()..lostReplies = 1;
    final controller = _capture(server)..addPicked(_shots(1, 2));
    expect(await controller.upload(), isFalse);

    controller.addPicked(_shots(3, 4));
    expect(await controller.upload(), isTrue);
    expect(server.stored, [for (var i = 1; i <= 4; i++) 'camera_$i.jpg']);
    expect(controller.messages, isEmpty);
  });

  test(
    'bỏ hết ảnh của lần gửi lỗi rồi chụp ảnh khác: ảnh mới vẫn lên',
    () async {
      final server = _Server()..lostReplies = 1;
      final controller = _capture(server)..addPicked(_shots(1, 1));
      expect(await controller.upload(), isFalse);

      controller
        ..removeAt(0)
        ..addPicked(_shots(2, 2));
      expect(await controller.upload(), isTrue);
      expect(server.stored, contains('camera_2.jpg'));
    },
  );

  test('ảnh bị từ chối: báo theo số ảnh, không hiện tên file', () async {
    final server = _Server()..reject = {'camera_2.jpg': 'ảnh mờ'};
    final controller = _capture(server)..addPicked(_shots(1, 3));
    expect(await controller.upload(), isTrue);
    expect(controller.messages, ['Ảnh 02: ảnh mờ']);
  });

  test('lô sau lỗi mạng: lý do từ chối của lô trước vẫn còn', () async {
    final server = _Server()
      ..reject = {'camera_2.jpg': 'ảnh mờ', 'camera_6.jpg': 'trùng'}
      ..failAdds = 1;
    final controller = _capture(server)..addPicked(_shots(1, 6));
    expect(await controller.upload(), isFalse);
    expect(await controller.upload(), isTrue);
    expect(controller.messages, ['Ảnh 02: ảnh mờ', 'Ảnh 06: trùng']);
  });

  test('đã đủ ảnh: báo, không bỏ ảnh im lặng', () {
    final controller = _capture(_Server(), maxPhotos: 1)
      ..addPicked(_shots(1, 1));
    expect(
      controller.addShot('x.jpg', Uint8List(1), DateTime.utc(2026, 12)),
      contains('đủ 1 ảnh'),
    );
    expect(controller.shots, hasLength(1));
  });
}
