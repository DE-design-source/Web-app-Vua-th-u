import 'package:camera/camera.dart';

enum CaptureMode { photo, video }

typedef CameraControllerFactory = CameraController Function(
  CameraDescription camera, {
  required CaptureMode mode,
});

/// Video quay ở bitrate cố định (khoảng 27 MB mỗi phút) để file nhẹ, tải lên được khi mạng yếu.
const int captureVideoBitrate = 3500000;
const int captureAudioBitrate = 96000;

/// Ảnh: đủ cảm biến (4:3, độ phân giải cao nhất) để 1x rộng và nét như máy ảnh của điện thoại;
/// 1080p là khung 16:9 cắt hai bên. Video: 720p, đủ xem công trình mà file nhẹ.
ResolutionPreset capturePreset(CaptureMode mode) => switch (mode) {
  CaptureMode.photo => ResolutionPreset.max,
  CaptureMode.video => ResolutionPreset.high,
};

/// Quay tối đa bao lâu để video không vượt [maxBytes] ở bitrate trên (chừa 15% vì máy mã hoá
/// có lúc vượt bitrate), không quá [cap].
Duration captureVideoLimit(
  int maxBytes, {
  Duration cap = const Duration(minutes: 3),
}) {
  final seconds =
      maxBytes * 8 * 0.85 / (captureVideoBitrate + captureAudioBitrate);
  final limit = Duration(seconds: seconds.floor());
  return limit < cap ? limit : cap;
}

CameraController newCaptureController(
  CameraDescription camera, {
  required CaptureMode mode,
}) {
  final video = mode == CaptureMode.video;
  return CameraController(
    camera,
    capturePreset(mode),
    enableAudio: video,
    videoBitrate: video ? captureVideoBitrate : null,
    audioBitrate: video ? captureAudioBitrate : null,
  );
}
