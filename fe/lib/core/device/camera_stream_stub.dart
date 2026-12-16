import 'package:buildmap/core/device/camera_stream_state.dart';

/// Ngoài web: máy ảnh của hệ điều hành tự báo lỗi, không cần dò.
CameraStream cameraStreamState() => CameraStream.unknown;
