import 'package:buildmap/core/utils/province_order.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

final RegExp _area = RegExp(
  r'^(phường|xã|đặc khu|thị trấn|thị xã|quận|huyện|tỉnh|thành phố|p\.|x\.|q\.|tp)',
  caseSensitive: false,
);

/// Số nhà, tên đường trong địa chỉ 1 dòng (dự án tạo từ công trình CTV, dự án cũ): các đoạn trước
/// phường / quận / tỉnh. "45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng" -> "45 Nguyễn Văn Linh".
String ntStreetOf(String address) {
  final parts = [for (final p in address.split(',')) p.trim()];
  return parts
      .take(parts.length - 1)
      .takeWhile((p) => !_area.hasMatch(p))
      .join(', ');
}

/// Phần địa chỉ của form dự án: tỉnh, phường, số nhà, ghim. Không đụng tới thì gửi lại đúng
/// địa chỉ đang lưu, để máy chủ không ghép lại địa chỉ (mất số nhà) và không bỏ toạ độ.
mixin NtFormAddress on ChangeNotifier {
  ContractorRepository get repo;
  NtProject? get project;

  List<NtDivision>? _divisions;
  late final String _oldStreet = switch (project) {
    null => '',
    final p when p.street.isNotEmpty || p.ward.isNotEmpty => p.street,
    final p => ntStreetOf(p.address),
  };

  late String street = _oldStreet;
  late String province = project?.province ?? '';
  late String ward = project?.ward ?? '';

  /// Ghim tay trên bản đồ; null thì máy chủ tra theo địa chỉ.
  LatLng? pin;
  String? provinceError;
  String? wardError;

  /// Đổi rồi báo màn hình vẽ lại (bỏ qua khi form đã đóng).
  void update(VoidCallback change);

  /// Người dùng đã đổi tỉnh, phường hoặc số nhà.
  bool get addressChanged =>
      street.trim() != _oldStreet.trim() ||
      province != (project?.province ?? '') ||
      ward != (project?.ward ?? '');

  bool get keepsAddress => project != null && !addressChanged;

  /// Chỉ điền phường còn thiếu của dự án cũ: vẫn là chỗ đó, giữ toạ độ đã lưu.
  bool get _samePlace {
    final p = project;
    return p != null &&
        (!addressChanged ||
            p.ward.isEmpty &&
                street.trim() == _oldStreet.trim() &&
                (p.province.isEmpty || province == p.province));
  }

  String get preview => keepsAddress && (project?.address ?? '').isNotEmpty
      ? project?.address ?? ''
      : [street.trim(), ward, province].where((s) => s.isNotEmpty).join(', ');

  /// Điểm mở bản đồ ghim: ghim mới, hoặc vị trí đã lưu khi địa chỉ chưa đổi sang chỗ khác.
  LatLng? get pinStart => switch ((project?.lat, project?.lng)) {
    _ when pin != null => pin,
    (final double lat, final double lng) when _samePlace => LatLng(lat, lng),
    _ => null,
  };

  /// Toạ độ gửi kèm; null: máy chủ giữ toạ độ cũ (địa chỉ không đổi) hoặc tra theo địa chỉ mới.
  LatLng? get pinToSend => pin ?? (keepsAddress ? null : pinStart);

  List<String> get provinceNames => featuredProvincesFirst([
    for (final d in _divisions ?? const <NtDivision>[]) d.name,
  ]);

  List<String> get wardNames => [
    for (final d in _divisions ?? const <NtDivision>[])
      if (d.name == province) ...d.wards,
  ];

  /// '' khi đã có danh sách; lỗi thì trả câu báo (lần sau tải lại).
  Future<String> loadDivisions() async {
    if (_divisions != null) return '';
    try {
      _divisions = await repo.divisions();
      return '';
    } on ApiException catch (e) {
      return e.message;
    }
  }

  void setStreet(String value) => update(() => street = value);
  void setPin(LatLng value) => update(() => pin = value);

  void setProvince(String value) {
    if (value == province) return;
    update(() {
      province = value;
      ward = '';
      pin = null;
      provinceError = null;
    });
  }

  void setWard(String value) {
    if (value == ward) return;
    update(() {
      ward = value;
      pin = null;
      wardError = null;
    });
  }

  /// Báo ô còn thiếu; địa chỉ đang lưu giữ nguyên thì không bắt chọn lại.
  bool checkAddress() {
    final keep = keepsAddress;
    provinceError = keep || province.isNotEmpty
        ? null
        : 'Cần tỉnh / thành phố.';
    wardError = keep || ward.isNotEmpty ? null : 'Cần phường / xã.';
    return provinceError == null && wardError == null;
  }
}
