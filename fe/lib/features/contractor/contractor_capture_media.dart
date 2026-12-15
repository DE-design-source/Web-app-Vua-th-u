import 'package:buildmap/core/device/capture_location.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';
import 'package:flutter/foundation.dart';

/// Hàng chờ của nhật ký đang chụp: ảnh (kèm vị trí lúc chụp), video, hạng mục.
mixin NtCaptureMedia on ChangeNotifier {
  static const int maxPhotos = 30;
  static const int maxVideos = 5;
  static const int maxVideoBytes = 200 * 1024 * 1024;

  List<NtShot> shots = const [];
  List<UploadFile> videos = const [];
  Set<String> categories = const {};

  /// Vị trí, địa chỉ hiện tại để gắn vào ảnh vừa chụp.
  DevicePosition? get position;
  String get address;

  /// Báo đổi (bỏ qua khi màn đã đóng).
  void notifyMedia();

  bool get full => shots.length >= maxPhotos;
  bool get videosFull => videos.length >= maxVideos;
  bool get hasMedia => shots.isNotEmpty || videos.isNotEmpty;

  /// Thêm ảnh vừa chụp kèm [place] lúc bấm (mặc định vị trí hiện tại); trả về lý do khi không nhận.
  String addShot(
    String name,
    Uint8List bytes,
    DateTime takenAt, {
    CapturePlace? place,
  }) {
    if (full) return 'Mỗi nhật ký tối đa $maxPhotos ảnh.';
    final at = place ?? (position: position, address: address);
    final p = at.position;
    shots = [
      ...shots,
      NtShot(
        name: name,
        bytes: bytes,
        takenAt: takenAt,
        lat: p?.lat,
        lng: p?.lng,
        address: at.address,
      ),
    ];
    notifyMedia();
    return '';
  }

  void removeAt(int index) {
    shots = [...shots]..removeAt(index);
    notifyMedia();
  }

  /// Thêm video chờ tải; trả về lý do khi không nhận.
  String addVideo(UploadFile video) {
    if (videosFull) return 'Tối đa $maxVideos video.';
    if (video.bytes.length > maxVideoBytes) return 'Video tối đa 200 MB.';
    videos = [...videos, video];
    notifyMedia();
    return '';
  }

  void removeVideoAt(int index) {
    videos = [...videos]..removeAt(index);
    notifyMedia();
  }

  void toggleCategory(String category) {
    categories = categories.contains(category)
        ? ({...categories}..remove(category))
        : {...categories, category};
    notifyMedia();
  }

  /// Số ảnh, video đang chờ: "3 ảnh + 1 video".
  String get mediaLabel => [
    if (shots.isNotEmpty) '${shots.length} ảnh',
    if (videos.isNotEmpty) '${videos.length} video',
  ].join(' + ');
}
