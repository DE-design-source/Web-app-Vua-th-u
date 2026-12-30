import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:image_picker/image_picker.dart';

/// Chọn ảnh có sẵn trong máy; [room] là số ảnh còn thêm được.
typedef CapturePhotoPicker = Future<List<XFile>> Function(int room);

/// Thư viện của máy, thu nhỏ và nén sẵn (Android cần giới hạn từ 2 ảnh trở lên).
Future<List<XFile>> pickCapturePhotos(int room) => ImagePicker().pickMultiImage(
  maxWidth: 1920,
  maxHeight: 1920,
  imageQuality: 85,
  limit: room < 2 ? 2 : room,
);

/// Thẩm định viên thêm ảnh chọn từ máy (30/12/2026): không in chữ, máy chủ đọc EXIF,
/// vị trí hiện tại chỉ dùng khi ảnh không có toạ độ. Trả về lý do khi không thêm hết.
Future<String> pickCaptureShots(
  CaptureController controller, {
  CapturePhotoPicker pick = pickCapturePhotos,
}) async {
  final room = controller.maxPhotos - controller.shots.length;
  if (room <= 0) {
    return 'Đã đủ ${controller.maxPhotos} ảnh, ảnh chọn không được thêm.';
  }
  final files = await pick(room);
  final at = controller.place;
  final shots = [
    for (final f in files.take(room))
      ShotModel(
        name: f.name,
        bytes: await f.readAsBytes(),
        position: at.position,
        address: at.address,
      ),
  ];
  if (shots.isNotEmpty) controller.addPicked(shots);
  return files.length > room ? 'Chỉ thêm được $room ảnh nữa.' : '';
}
