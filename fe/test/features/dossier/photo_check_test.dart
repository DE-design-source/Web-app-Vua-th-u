import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/features/dossier/photo_check_controller.dart';
import 'package:buildmap/features/dossier/photo_check_repository.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_photo_check_repository.dart';

ShotModel _shot(String name) =>
    ShotModel(name: name, bytes: Uint8List.fromList([1, 2]));

void main() {
  test('kiểm lần lượt: đạt, chưa đạt (nối lỗi), lỗi mạng', () async {
    final repo = FakePhotoCheckRepository()
      ..problems['b'] = ['Ảnh mờ', 'Không thấy công trình']
      ..failing.add('c');
    final checks = PhotoChecks(repo);
    addTearDown(checks.dispose);
    checks
      ..run(_shot('a'))
      ..run(_shot('b'))
      ..run(_shot('c'));
    expect(checks['c']?.text, PhotoChecks.waiting);
    await pumpEventQueue();
    expect(checks['a']?.state, PhotoCheckState.ok);
    expect(checks['a']?.text, 'Đạt');
    expect(checks['b']?.text, 'Ảnh mờ · Không thấy công trình');
    expect(checks['c']?.text, 'Chưa kiểm được, sẽ kiểm khi tải lên');
    expect(checks.tally(['a', 'b', 'c']), '1 đạt · 1 chưa đạt');
  });

  test('bấm tải lên: ảnh chưa kiểm thì bỏ, máy chủ kiểm lúc nộp', () async {
    final repo = FakePhotoCheckRepository()..gate = Completer<void>();
    final checks = PhotoChecks(repo);
    addTearDown(checks.dispose);
    checks
      ..run(_shot('a'))
      ..run(_shot('b'));
    await pumpEventQueue();
    expect(checks['a']?.text, 'AI đang kiểm tra…');
    expect(checks.tally(['a', 'b']), '2 đang kiểm');
    checks.stop();
    expect(checks['b']?.text, 'Kiểm khi tải lên');
    repo.gate?.complete();
    await pumpEventQueue();
    expect(repo.checked, ['a']);
    expect(checks['a']?.text, 'Đạt');
  });

  test('bỏ ảnh đang chờ thì không kiểm nữa', () async {
    final repo = FakePhotoCheckRepository()..gate = Completer<void>();
    final checks = PhotoChecks(repo);
    addTearDown(checks.dispose);
    checks
      ..run(_shot('a'))
      ..run(_shot('b'))
      ..forget('b');
    repo.gate?.complete();
    await pumpEventQueue();
    expect(repo.checked, ['a']);
    expect(checks['b'], isNull);
  });

  test(
    'POST /photos/check: file trong phần "file", meta có giờ, vị trí, sai số',
    () async {
      final server = signedInServer();
      String? body;
      server.routes['POST /photos/check'] = (request) {
        body = utf8.decode(request.bodyBytes, allowMalformed: true);
        return (
          200,
          ok({
            'problems': ['Ảnh trùng'],
            'ai': true,
          }),
        );
      };
      final result = await ApiPhotoCheckRepository(server.client()).check(
        ShotModel(
          name: 'camera_1.png',
          bytes: Uint8List.fromList([1]),
          takenAt: DateTime.utc(2026, 12, 1, 2),
          position: const DevicePosition(lat: 16.05, lng: 108.2, accuracy: 6.4),
          address: 'Hải Châu',
        ),
      );
      expect(result.problems, ['Ảnh trùng']);
      expect(body, contains('name="file"; filename="camera_1.png"'));
      expect(body, contains('"t":"2026-12-01 09:00"'));
      expect(body, contains('"acc":6'));
      expect(body, contains('"addr":"Hải Châu"'));
    },
  );
}
