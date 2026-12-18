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
  _FakeController({required this.audio});

  final bool audio;
  final Completer<void> initialized = Completer<void>();
  final Completer<void> recordingStarted = Completer<void>();
  bool isDisposed = false;
  int startCalls = 0;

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

  @override
  Future<void> startVideoRecording({
    onLatestImageAvailable? onAvailable,
    bool enablePersistentRecording = true,
  }) {
    startCalls++;
    return recordingStarted.future;
  }
}

class _Harness {
  _Harness({this.watch = false});

  final bool watch;
  final controllers = <_FakeController>[];
  final errors = <String>[];
  CameraStream stream = CameraStream.live;

  late final camera = CaptureCamera(
    onVideo: (_) {},
    onError: errors.add,
    listCameras: () async => const [_back],
    newController: (_, {required mode}) {
      final c = _FakeController(audio: mode == CaptureMode.video);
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
  test('chụp ảnh dùng độ phân giải cao nhất (4:3 đủ cảm biến), video 720p', () {
    expect(capturePreset(CaptureMode.photo), ResolutionPreset.max);
    expect(capturePreset(CaptureMode.video), ResolutionPreset.high);
  });

  test('thời lượng quay tối đa không để video vượt giới hạn dung lượng', () {
    const mb = 1024 * 1024;
    for (final limit in [100 * mb, 200 * mb]) {
      final d = captureVideoLimit(limit);
      expect(d, lessThanOrEqualTo(const Duration(minutes: 3)));
      final bytes =
          d.inSeconds * (captureVideoBitrate + captureAudioBitrate) / 8;
      expect(bytes, lessThan(limit * 0.9));
    }
    expect(captureVideoLimit(20 * mb), lessThan(const Duration(minutes: 1)));
  });

  test('thời gian còn quay được giảm dần, không âm', () {
    final camera = CaptureCamera(
      onVideo: (_) {},
      onError: (_) {},
      maxVideo: const Duration(seconds: 90),
    )..elapsed = const Duration(seconds: 30);
    expect(camera.remaining, const Duration(seconds: 60));
    camera.elapsed = const Duration(seconds: 95);
    expect(camera.remaining, Duration.zero);
    camera.dispose();
  });

  test('mở máy ảnh xong thì gán controller', () async {
    final h = _Harness();
    await h.openReady();

    expect(h.camera.camera, same(h.controllers.single));
    expect(h.controllers.single.audio, isFalse);
  });

  test('đổi sang quay video khi đang mở thì mở lại có thu âm', () async {
    final h = _Harness();
    final opening = h.camera.open();
    await pumpEventQueue();

    final switching = h.camera.setMode(CaptureMode.video);
    h.controllers.first.initialized.complete();
    await opening;
    await pumpEventQueue();
    h.controllers.last.initialized.complete();
    await switching;

    expect(h.controllers, hasLength(2));
    expect(h.controllers.first.isDisposed, isTrue);
    expect(h.controllers.last.audio, isTrue);
    expect(h.camera.camera, same(h.controllers.last));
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

  test(
    'đóng máy ảnh khi đang bắt đầu quay thì không bật trạng thái quay',
    () async {
      final h = _Harness();
      await h.openReady();
      final c = h.controllers.single;

      final starting = h.camera.startRecording();
      await pumpEventQueue();
      await h.camera.close();
      c.recordingStarted.complete();
      await starting;

      expect(h.camera.recording, isFalse);
      expect(h.camera.camera, isNull);
    },
  );

  test('bắt đầu quay bình thường thì bật trạng thái quay', () async {
    final h = _Harness();
    await h.openReady();

    final starting = h.camera.startRecording();
    h.controllers.single.recordingStarted.complete();
    await starting;

    expect(h.camera.recording, isTrue);
    h.camera.dispose();
  });

  test(
    'đang quay mà rời app: mở lại thì báo video đã bị bỏ, một lần',
    () async {
      final h = _Harness();
      await h.openReady();
      h.controllers.single.recordingStarted.complete();
      await h.camera.startRecording();

      await h.camera.close();
      await h.openReady();
      expect(h.errors.single, contains('Video đang quay đã bị bỏ'));

      await h.camera.close();
      await h.openReady();
      expect(h.errors, hasLength(1));
      h.camera.dispose();
    },
  );

  test('bấm quay hai lần liền: chỉ gọi máy ảnh một lần', () async {
    final h = _Harness();
    await h.openReady();
    final first = h.camera.startRecording();
    final second = h.camera.startRecording();
    h.controllers.single.recordingStarted.complete();
    await Future.wait([first, second]);

    expect(h.controllers.single.startCalls, 1);
    expect(h.camera.recording, isTrue);
    expect(h.camera.busy, isFalse);
    h.camera.dispose();
  });

  test('bắt đầu quay lỗi không phải CameraException (web): vẫn báo', () async {
    final h = _Harness();
    await h.openReady();
    final starting = h.camera.startRecording();
    h.controllers.single.recordingStarted.completeError(StateError('DOM'));
    await starting;

    expect(h.errors, ['Chưa quay được video, thử lại nhé.']);
    expect(h.camera.busy, isFalse);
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
