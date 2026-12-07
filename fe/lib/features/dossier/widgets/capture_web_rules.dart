import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Có đóng máy ảnh khi app đổi trạng thái [state] không.
///
/// Bản web: hộp hỏi quyền máy ảnh của Safari, kéo thanh thông báo cũng báo
/// "inactive"; đóng lúc đó thì mở lại sẽ hỏi quyền mãi. Chỉ đóng khi trang ẩn.
bool shouldCloseCamera(AppLifecycleState state, {bool isWeb = kIsWeb}) => isWeb
    ? state == AppLifecycleState.hidden || state == AppLifecycleState.paused
    : state == AppLifecycleState.inactive;

const _videoExtensions = {
  'video/mp4': 'mp4',
  'video/webm': 'webm',
  'video/quicktime': 'mov',
};

/// Tên file video gửi lên: giữ [name] nếu có đuôi; bản web đặt tên là một dãy số
/// không đuôi nên lấy đuôi theo [mimeType] (mặc định mp4) để máy chủ nhận ra video.
String captureVideoName(String name, String? mimeType, int stamp) {
  if (name.contains('.')) return name;
  final mime = (mimeType ?? '').split(';').first.trim().toLowerCase();
  return 'video_$stamp.${_videoExtensions[mime] ?? 'mp4'}';
}
