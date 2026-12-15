import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_web_rules.dart';
import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeController extends Fake implements CameraController {
  bool isDisposed = false;

  @override
  Future<void> initialize() async {}
  @override
  Future<void> dispose() async => isDisposed = true;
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
  }) async {}
  @override
  Future<XFile> stopVideoRecording() async =>
      isDisposed ? throw StateError('đã đóng') : XFile('v.mp4');
}

void main() {
  test('đang quay mà rời app: giữ phần video đã quay rồi mới đóng', () async {
    final videos = <XFile>[];
    final controller = _FakeController();
    final camera = CaptureCamera(
      onVideo: videos.add,
      onError: (_) {},
      listCameras: () async => const [
        CameraDescription(
          name: 'back',
          lensDirection: CameraLensDirection.back,
          sensorOrientation: 90,
        ),
      ],
      newController: (_, {required mode}) => controller,
    )..mode = CaptureMode.video;
    addTearDown(camera.dispose);
    await camera.open();
    await camera.startRecording();
    expect(camera.recording, isTrue);

    await releaseNtCamera(camera);

    expect(videos, hasLength(1));
    expect(camera.ready, isFalse);
    expect(controller.isDisposed, isTrue);
  });
}
