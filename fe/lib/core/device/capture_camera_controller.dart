import 'package:camera/camera.dart';

enum CaptureMode { photo, video }

typedef CameraControllerFactory = CameraController Function(
  CameraDescription camera, {
  required CaptureMode mode,
});

/// Ảnh: đủ cảm biến (4:3, độ phân giải cao nhất) để 1x rộng và nét như máy ảnh của điện thoại;
/// 1080p là khung 16:9 cắt hai bên. Video: 1080p cho file nhẹ.
ResolutionPreset capturePreset(CaptureMode mode) => switch (mode) {
  CaptureMode.photo => ResolutionPreset.max,
  CaptureMode.video => ResolutionPreset.veryHigh,
};

CameraController newCaptureController(
  CameraDescription camera, {
  required CaptureMode mode,
}) => CameraController(
  camera,
  capturePreset(mode),
  enableAudio: mode == CaptureMode.video,
);
