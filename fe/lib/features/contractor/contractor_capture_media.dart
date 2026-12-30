import 'package:buildmap/core/device/capture_location.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';
import 'package:flutter/foundation.dart';

/// Hàng chờ của nhật ký đang chụp: ảnh (kèm vị trí lúc chụp), hạng mục.
mixin NtCaptureMedia on ChangeNotifier {
  static const int maxPhotos = 30;

  List<NtShot> shots = const [];
  Set<String> categories = const {};

  /// Vị trí, địa chỉ hiện tại để gắn vào ảnh vừa chụp.
  DevicePosition? get position;
  String get address;

  /// Báo đổi (bỏ qua khi màn đã đóng).
  void notifyMedia();

  bool get full => shots.length >= maxPhotos;
  bool get hasMedia => shots.isNotEmpty;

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

  /// Ảnh chọn từ máy (đã có trong thư viện nên đánh dấu đã lưu); bỏ phần vượt [maxPhotos].
  void addPicked(List<NtShot> more) {
    if (more.isEmpty) return;
    shots = [...shots, ...more.take(maxPhotos - shots.length)];
    notifyMedia();
  }

  void removeAt(int index) {
    shots = [...shots]..removeAt(index);
    notifyMedia();
  }

  void toggleCategory(String category) {
    categories = categories.contains(category)
        ? ({...categories}..remove(category))
        : {...categories, category};
    notifyMedia();
  }

  /// Số ảnh đang chờ: "3 ảnh"; rỗng khi chưa có.
  String get mediaLabel => shots.isEmpty ? '' : '${shots.length} ảnh';
}
