import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Có đóng máy ảnh nhật ký khi app đổi trạng thái [state] không.
///
/// Bản web: hộp hỏi quyền máy ảnh của Safari, kéo thanh thông báo cũng báo
/// "inactive"; đóng lúc đó thì mở lại sẽ hỏi quyền mãi. Chỉ đóng khi trang ẩn.
bool ntShouldCloseCamera(AppLifecycleState state, {bool isWeb = kIsWeb}) =>
    isWeb
    ? state == AppLifecycleState.hidden || state == AppLifecycleState.paused
    : state == AppLifecycleState.inactive;

/// Nhả máy ảnh khi app rời màn hình (cuộc gọi, thanh thông báo); đang quay thì dừng trước
/// để video đã quay được nhận qua `onVideo`, không bị bỏ.
Future<void> releaseNtCamera(CaptureCamera camera) async {
  if (camera.recording) await camera.stopRecording();
  await camera.close();
}

const _videoExtensions = {
  'video/mp4': 'mp4',
  'video/webm': 'webm',
  'video/quicktime': 'mov',
};

/// Tên video gửi lên: giữ [name] nếu có đuôi; bản web đặt tên là một dãy số
/// không đuôi nên lấy đuôi theo [mimeType] (mặc định mp4) để máy chủ nhận ra video.
String ntVideoName(String name, String? mimeType, int n) {
  if (name.contains('.')) return name;
  final mime = (mimeType ?? '').split(';').first.trim().toLowerCase();
  return 'video-$n.${_videoExtensions[mime] ?? 'mp4'}';
}

/// Đọc video vừa quay [file] rồi thêm vào [controller]; trả về câu báo lỗi (rỗng là được).
Future<String> addNtCaptureVideo(
  ContractorCaptureController controller,
  XFile file,
) async {
  try {
    if (await file.length() > ContractorCaptureController.maxVideoBytes) {
      return 'Video tối đa 200 MB.';
    }
    final bytes = await file.readAsBytes();
    final name = ntVideoName(
      file.name,
      file.mimeType,
      controller.videos.length + 1,
    );
    return controller.addVideo(UploadFile(name: name, bytes: bytes));
  } on Exception {
    return 'Không đọc được video vừa quay.';
  }
}
