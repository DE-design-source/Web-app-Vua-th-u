import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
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

/// Chọn tối đa [room] ảnh từ máy; máy chủ đọc giờ, vị trí trong EXIF của ảnh.
Future<List<ShotModel>> pickCaptureShots(ImagePicker picker, int room) async {
  final files = await picker.pickMultiImage(
    limit: room > 1 ? room : null,
    requestFullMetadata: true,
  );
  return [
    for (final f in files.take(room))
      ShotModel(name: f.name, bytes: await f.readAsBytes()),
  ];
}

/// Đọc video vừa quay [file] rồi thêm vào [controller]; trả về câu báo lỗi (rỗng là được).
Future<String> addCaptureVideo(CaptureController controller, XFile file) async {
  try {
    if (await file.length() > CaptureController.maxVideoBytes) {
      return 'Video tối đa 100 MB.';
    }
    final bytes = await file.readAsBytes();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final name = captureVideoName(file.name, file.mimeType, stamp);
    return controller.addVideo(UploadFile(name: name, bytes: bytes));
  } on Exception {
    return 'Không đọc được video vừa quay.';
  }
}
