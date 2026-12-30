import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_capture_media.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';
import 'package:image_picker/image_picker.dart';

/// Chọn ảnh có sẵn trong máy; [room] là số ảnh còn thêm được.
typedef NtGalleryPicker = Future<List<XFile>> Function(int room);

/// Thư viện của máy, thu nhỏ và nén sẵn (Android cần giới hạn từ 2 ảnh trở lên).
Future<List<XFile>> ntPickGallery(int room) => ImagePicker().pickMultiImage(
  maxWidth: 1920,
  maxHeight: 1920,
  imageQuality: 85,
  limit: room < 2 ? 2 : room,
);

/// Nhà thầu thêm ảnh chọn từ máy vào nhật ký (30/12/2026): không in chữ, không lưu lại vào máy.
/// Trả về lý do khi không thêm hết.
Future<String> ntAddGalleryShots(
  ContractorCaptureController capture, {
  NtGalleryPicker pick = ntPickGallery,
}) async {
  final room = NtCaptureMedia.maxPhotos - capture.shots.length;
  if (room <= 0) return 'Mỗi nhật ký tối đa ${NtCaptureMedia.maxPhotos} ảnh.';
  final files = await pick(room);
  final p = capture.position;
  final now = DateTime.now();
  capture.addPicked([
    for (final f in files.take(room))
      NtShot(
        name: f.name,
        bytes: await f.readAsBytes(),
        takenAt: now,
        lat: p?.lat,
        lng: p?.lng,
        address: capture.address,
        saved: true,
      ),
  ]);
  return files.length > room ? 'Chỉ thêm được $room ảnh nữa.' : '';
}
