import 'dart:convert';

import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/core/utils/json_reader.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';

/// Kết quả lưu: đối tượng mới kèm câu báo của máy chủ.
class NtSaved<T> {
  const NtSaved(this.value, this.message);

  final T value;
  final String message;
}

/// Link công khai `{code, path}`: `/bc/<mã>` (báo cáo) hoặc `/nt/<mã>` (hồ sơ năng lực).
class NtLink {
  const NtLink({required this.code, required this.path});

  factory NtLink.fromJson(Json json) =>
      NtLink(code: json.str('code'), path: json.str('path'));

  final String code;
  final String path;
}

/// Kết quả tải ảnh dự án / nhật ký lên.
class NtUploadResult {
  const NtUploadResult({
    required this.logId,
    required this.photos,
    required this.videos,
    required this.skipped,
    required this.message,
  });

  factory NtUploadResult.fromJson(Json json) => NtUploadResult(
    logId: json.objectOrNull('log')?.intOrNull('id'),
    photos: json.intOrNull('photos') ?? 0,
    videos: json.intOrNull('videos') ?? 0,
    skipped: json.strings('skipped'),
    message: json['message'] is String ? json.str('message') : '',
  );

  /// Nhật ký vừa tạo (null với ảnh dự án).
  final int? logId;
  final int photos;
  final int videos;

  /// Lý do từng file bị bỏ qua.
  final List<String> skipped;
  final String message;
}

/// Một mục trong màn Khám phá: nhật ký mới nhất của một dự án.
class NtExploreItem {
  const NtExploreItem({
    required this.logId,
    required this.company,
    required this.verified,
    required this.kind,
    required this.role,
    required this.staff,
    required this.phone,
    required this.project,
    required this.address,
    required this.note,
    required this.takenAt,
    required this.lat,
    required this.lng,
    required this.distanceKm,
    required this.photos,
    required this.photoCount,
    required this.portfolio,
    required this.mine,
  });

  factory NtExploreItem.fromJson(Json json) => NtExploreItem(
    logId: json.integer('log_id'),
    company: json.str('company'),
    verified: json['verified'] == true,
    kind: _text(json, 'kind'),
    role: _text(json, 'role'),
    staff: _text(json, 'staff'),
    phone: _text(json, 'phone'),
    project: _text(json, 'project'),
    address: _text(json, 'address'),
    note: _text(json, 'note'),
    takenAt: json.time('taken_at'),
    lat: json.doubleOrNull('lat'),
    lng: json.doubleOrNull('lng'),
    distanceKm: json.doubleOrNull('distance_km'),
    photos: json.strings('photos'),
    photoCount: json.intOrNull('photo_count') ?? 0,
    portfolio: _text(json, 'portfolio'),
    mine: json['mine'] == true,
  );

  final int logId;
  final String company;
  final bool verified;
  final String kind;
  final String role;
  final String staff;
  final String phone;
  final String project;
  final String address;
  final String note;
  final DateTime takenAt;
  final double? lat;
  final double? lng;
  final double? distanceKm;

  /// Đường dẫn công khai của ảnh (tương đối), thêm `?size=small` để lấy ảnh nhỏ.
  final List<String> photos;
  final int photoCount;

  /// Hồ sơ năng lực `/nt/<mã>` (tương đối).
  final String portfolio;
  final bool mine;
}

String _text(Json json, String key) => json[key] is String ? json.str(key) : '';

/// Tỉnh / thành và danh sách phường / xã (`GET /geo/divisions`).
class NtDivision {
  const NtDivision({
    required this.name,
    required this.full,
    required this.wards,
  });

  factory NtDivision.fromJson(Json json) => NtDivision(
    name: json.str('name'),
    full: _text(json, 'full'),
    wards: json.strings('wards'),
  );

  /// Tên ngắn, vd "TP. Hồ Chí Minh".
  final String name;

  /// Tên đầy đủ, vd "Thành phố Hồ Chí Minh".
  final String full;
  final List<String> wards;
}

/// Địa điểm tìm theo địa chỉ (ghim dự án).
class NtPlace {
  const NtPlace({required this.name, required this.lat, required this.lng});

  factory NtPlace.fromJson(Json json) => NtPlace(
    name: _text(json, 'name'),
    lat: json.number('lat'),
    lng: json.number('lng'),
  );

  final String name;
  final double lat;
  final double lng;
}

/// Dữ liệu gửi khi tạo / sửa dự án (`POST`, `PUT /nt/projects`).
class NtProjectInput {
  const NtProjectInput({
    required this.name,
    this.address = '',
    this.province = '',
    this.ward = '',
    this.street = '',
    this.kind = '',
    this.status = NtStatus.dangThiCong,
    this.finishedYear,
    this.progress,
    this.lat,
    this.lng,
  });

  /// Đổi tình trạng như nút "Đánh dấu hoàn thành" của app cũ: giữ tên, địa chỉ, loại.
  factory NtProjectInput.withStatus(NtProject project, NtStatus status) =>
      NtProjectInput(
        name: project.name,
        address: project.address,
        kind: project.kind,
        status: status,
      );

  final String name;

  /// Địa chỉ 1 dòng: chỉ dùng khi không có tỉnh / phường.
  final String address;
  final String province;
  final String ward;
  final String street;
  final String kind;
  final NtStatus status;

  /// Chỉ gửi khi [status] là hoàn thành.
  final int? finishedYear;

  /// Tiến độ 0-100, chỉ gửi khi sửa dự án đang thi công.
  final int? progress;
  final double? lat;
  final double? lng;

  Map<String, Object?> toJson() => {
    'name': name,
    if (address.isNotEmpty) 'address': address,
    'province': province,
    'ward': ward,
    'street': street,
    'kind': kind,
    'status': status.apiValue,
    if (status == NtStatus.hoanThanh && finishedYear != null)
      'finished_year': finishedYear,
    if (status == NtStatus.dangThiCong && progress != null)
      'progress': progress,
    if (lat != null && lng != null) ...{'lat': lat, 'lng': lng},
  };
}

/// Trường `meta` của nhật ký: giờ chụp, GPS, địa chỉ in trên ảnh.
class NtLogMeta {
  const NtLogMeta({
    required this.takenAt,
    this.lat,
    this.lng,
    this.address = '',
  });

  final DateTime takenAt;
  final double? lat;
  final double? lng;
  final String address;

  /// `t` là "YYYY-MM-DD HH:MM" giờ Việt Nam.
  Map<String, Object?> toJson() => {
    't': formatVietnamMinute(takenAt),
    'lat': lat,
    'lng': lng,
    'addr': address,
  };

  /// Các ô chữ gửi kèm nhật ký; [logId]: thêm file vào nhật ký đã có.
  Map<String, String> fields(String note, int? logId) => {
    'note': note,
    'meta': jsonEncode(toJson()),
    'log': ?logId?.toString(),
  };
}
