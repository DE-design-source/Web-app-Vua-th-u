import 'dart:async';

import 'package:buildmap/core/device/capture_camera.dart';
import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';

const _back = CameraDescription(
  name: 'back',
  lensDirection: CameraLensDirection.back,
  sensorOrientation: 90,
);

class _FakeController extends Fake implements CameraController {
  final Completer<void> initialized = Completer<void>();
  bool isDisposed = false;

  @override
  Future<void> initialize() => initialized.future;

  @override
  Future<void> dispose() async => isDisposed = true;

  /// Lỗi khi chụp; null thì chụp được.
  Object? pictureError;

  @override
  Future<XFile> takePicture() async {
    final error = pictureError;
    if (error != null) throw error;
    return XFile('photo.jpg');
  }

  @override
  Future<void> setFlashMode(FlashMode mode) async {}

  @override
  Future<double> getMinZoomLevel() async => 1;

  @override
  Future<double> getMaxZoomLevel() async => 5;
}

class _Harness {
  _Harness({this.watch = false});

  final bool watch;
  final controllers = <_FakeController>[];
  final errors = <String>[];
  CameraStream stream = CameraStream.live;

  late final camera = CaptureCamera(
    onError: errors.add,
    listCameras: () async => const [_back],
    newController: (_) {
      final c = _FakeController();
      controllers.add(c);
      return c;
    },
    streamState: () => stream,
    watch: watch,
  );

  Future<void> openReady() async {
    final opening = camera.open();
    await pumpEventQueue();
    controllers.last.initialized.complete();
    await opening;
  }

  Future<void> openFailing(String code) async {
    final opening = camera.open();
    await pumpEventQueue();
    controllers.last.initialized.completeError(CameraException(code, null));
    await opening;
  }
}

void main() {
  test(
    'chỉ chụp ảnh: độ phân giải cao nhất (4:3 đủ cảm biến), không bật micro',
    () {
      final c = newCaptureController(_back);
      expect(c.resolutionPreset, ResolutionPreset.max);
      expect(c.enableAudio, isFalse);
    },
  );

  test('mở máy ảnh xong thì gán controller', () async {
    final h = _Harness();
    await h.openReady();

    expect(h.camera.camera, same(h.controllers.single));
  });

  test('đóng khi đang mở thì nhả controller, không giữ máy ảnh', () async {
    final h = _Harness();
    final opening = h.camera.open();
    await pumpEventQueue();

    await h.camera.close();
    h.controllers.single.initialized.complete();
    await opening;

    expect(h.camera.camera, isNull);
    expect(h.controllers.single.isDisposed, isTrue);
  });

  test('gọi mở hai lần khi đang mở chỉ tạo một controller', () async {
    final h = _Harness();
    final first = h.camera.open();
    final second = h.camera.open();
    await pumpEventQueue();
    h.controllers.single.initialized.complete();
    await Future.wait([first, second]);

    expect(h.controllers, hasLength(1));
    expect(h.camera.camera, same(h.controllers.single));
  });

  test('bị từ chối quyền thì báo kiểm tra quyền trong Cài đặt', () async {
    final h = _Harness();
    await h.openFailing('CameraAccessDenied');

    expect(
      h.camera.error,
      'Không mở được máy ảnh. Kiểm tra quyền máy ảnh trong Cài đặt.',
    );
    expect(h.camera.camera, isNull);
    expect(h.controllers.single.isDisposed, isTrue);
  });

  test(
    'iPhone từ chối hoặc hạn chế quyền: cũng báo vào Cài đặt, không thử lại',
    () async {
      for (final code in [
        'CameraAccessDeniedWithoutPrompt',
        'CameraAccessRestricted',
        'AudioAccessDenied',
      ]) {
        final h = _Harness();
        await h.openFailing(code);

        expect(
          h.camera.error,
          'Không mở được máy ảnh. Kiểm tra quyền máy ảnh trong Cài đặt.',
          reason: code,
        );
        expect(h.camera.canRetry, isFalse, reason: code);
      }
    },
  );

  test('lỗi máy ảnh khác thì báo kèm mã lỗi và gợi ý thử lại', () async {
    final h = _Harness();
    await h.openFailing('NotAllowedError');

    expect(h.camera.error, contains('NotAllowedError'));
    expect(h.camera.error, contains('Bấm Mở máy ảnh để thử lại'));
  });

  test('mở lại sau lỗi thì xoá lỗi ngay và mở được máy ảnh', () async {
    final h = _Harness();
    await h.openFailing('NotAllowedError');
    var notified = 0;
    h.camera.addListener(() => notified++);

    final opening = h.camera.open();
    expect(h.camera.error, isEmpty);
    expect(notified, 1);
    await pumpEventQueue();
    h.controllers.last.initialized.complete();
    await opening;

    expect(h.controllers, hasLength(2));
    expect(h.camera.camera, same(h.controllers.last));
    expect(h.camera.error, isEmpty);
  });

  test(
    'chụp lỗi không phải CameraException (web): vẫn báo, nhả nút chụp',
    () async {
      final h = _Harness();
      await h.openReady();
      h.controllers.single.pictureError = StateError('DOMException');

      final shot = await h.camera.takePicture();

      expect(shot, isNull);
      expect(h.errors, ['Chưa chụp được, thử lại nhé.']);
      expect(h.camera.busy, isFalse);
    },
  );

  group('khung ngắm đen trên web (góp ý 16/12/2026)', () {
    test('luồng máy ảnh ngắt thì tự mở lại máy ảnh', () async {
      final h = _Harness(watch: true);
      await h.openReady();
      h.camera.checkStream();
      expect(h.controllers, hasLength(1));
      h.stream = CameraStream.dead;
      h.camera.checkStream();
      await pumpEventQueue();
      expect(h.controllers.first.isDisposed, isTrue);
      expect(h.controllers, hasLength(2));
      h.controllers.last.initialized.complete();
      await pumpEventQueue();
      expect(h.camera.camera, same(h.controllers.last));
      h.camera.dispose();
    });

    test('tắt hình thoáng qua thì chờ, tắt liền 3 lần mới mở lại', () async {
      final h = _Harness(watch: true);
      await h.openReady();
      h.stream = CameraStream.muted;
      h.camera
        ..checkStream()
        ..checkStream();
      expect(h.controllers, hasLength(1));
      h.camera.checkStream();
      await pumpEventQueue();
      expect(h.controllers, hasLength(2));
      h.camera.dispose();
    });
  });
}
