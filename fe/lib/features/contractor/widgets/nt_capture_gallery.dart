import 'package:buildmap/core/device/photo_shrink.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/utils/exif_gps.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_capture_media.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

/// Chọn ảnh có sẵn trong máy; [room] là số ảnh còn thêm được.
typedef NtGalleryPicker = Future<List<XFile>> Function(int room);

/// Thu nhỏ ảnh đã chọn trước khi đưa vào nhật ký.
typedef NtPhotoShrink = Future<Uint8List> Function(Uint8List source);

/// Thư viện của máy (Android cần giới hạn từ 2 ảnh trở lên). Android, iOS thu nhỏ sẵn, vẫn giữ EXIF;
/// web lấy ảnh gốc (trình duyệt thu nhỏ là mất toạ độ trong ảnh), app tự thu nhỏ bằng [ntShrinkGallery].
Future<List<XFile>> ntPickGallery(int room) => ImagePicker().pickMultiImage(
  maxWidth: kIsWeb ? null : 1920,
  maxHeight: kIsWeb ? null : 1920,
  imageQuality: kIsWeb ? null : 85,
  limit: room < 2 ? 2 : room,
);

/// Web: thu nhỏ ảnh gốc; Android, iOS: ảnh đã thu nhỏ lúc chọn.
Future<Uint8List> ntShrinkGallery(Uint8List source) =>
    kIsWeb ? shrinkPhoto(source) : Future.value(source);

/// Nhà thầu thêm ảnh chọn từ máy vào nhật ký (30/12/2026): không in chữ, không lưu lại vào máy.
/// Toạ độ lấy trong ảnh (góp ý 31/12/2026: nhà thầu hay về nhà mới tải ảnh lên), ảnh không có thì lấy
/// vị trí hiện tại. Trả về lý do khi không thêm hết.
Future<String> ntAddGalleryShots(
  ContractorCaptureController capture, {
  NtGalleryPicker pick = ntPickGallery,
  NtPhotoShrink shrink = ntShrinkGallery,
}) async {
  final room = NtCaptureMedia.maxPhotos - capture.shots.length;
  if (room <= 0) return 'Mỗi nhật ký tối đa ${NtCaptureMedia.maxPhotos} ảnh.';
  final files = await pick(room);
  final p = capture.position;
  final now = DateTime.now();
  final places = <String, String>{};
  final shots = <NtShot>[];
  for (final f in files.take(room)) {
    final raw = await f.readAsBytes();
    final gps = readExifGps(raw);
    shots.add(
      NtShot(
        name: f.name,
        bytes: await shrink(raw),
        takenAt: now,
        lat: gps?.lat ?? p?.lat,
        lng: gps?.lng ?? p?.lng,
        address: gps == null
            ? capture.address
            : await _placeOf(capture, gps.lat, gps.lng, places),
        saved: true,
      ),
    );
  }
  capture.addPicked(shots);
  return files.length > room ? 'Chỉ thêm được $room ảnh nữa.' : '';
}

/// Địa chỉ của toạ độ trong ảnh; ảnh cùng chỗ (lệch dưới ~100 m) chỉ tra một lần; lỗi thì để trống.
Future<String> _placeOf(
  ContractorCaptureController capture,
  double lat,
  double lng,
  Map<String, String> cache,
) async {
  final key = '${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)}';
  final known = cache[key];
  if (known != null) return known;
  try {
    return cache[key] = await capture.geocode(lat, lng);
  } on ApiException {
    return cache[key] = '';
  }
}
