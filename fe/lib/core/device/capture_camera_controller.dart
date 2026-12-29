import 'package:camera/camera.dart';

typedef CameraControllerFactory = CameraController Function(
  CameraDescription camera,
);

/// Ảnh: đủ cảm biến (4:3, độ phân giải cao nhất) để 1x rộng và nét như máy ảnh của điện thoại;
/// 1080p là khung 16:9 cắt hai bên. Chỉ chụp ảnh nên không cần micro.
CameraController newCaptureController(CameraDescription camera) =>
    CameraController(camera, ResolutionPreset.max, enableAudio: false);
