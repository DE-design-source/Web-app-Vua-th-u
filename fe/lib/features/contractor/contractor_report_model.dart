import 'package:buildmap/core/utils/json_reader.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';

String _text(Json json, String key) => json[key] is String ? json.str(key) : '';

/// Dự án trong hồ sơ năng lực công khai `GET /public/nt/{mã}`: tên, link báo cáo `/bc/<mã>`.
class NtPortfolioProject {
  const NtPortfolioProject({required this.name, required this.report});

  factory NtPortfolioProject.fromJson(Json json) => NtPortfolioProject(
    name: _text(json, 'name'),
    report: _text(json, 'report'),
  );

  final String name;

  /// Rỗng khi dự án chưa có nhật ký.
  final String report;
}

/// Nhật ký trước đây trên trang báo cáo.
class NtPublicLog {
  const NtPublicLog({
    required this.takenAt,
    required this.note,
    required this.gps,
    required this.address,
    required this.photos,
  });

  factory NtPublicLog.fromJson(Json json) => NtPublicLog(
    takenAt: json.time('taken_at'),
    note: _text(json, 'note'),
    gps: json['gps'] == true,
    address: _text(json, 'address'),
    photos: json.strings('photos'),
  );

  final DateTime takenAt;
  final String note;
  final bool gps;
  final String address;
  final List<String> photos;
}

/// Trang báo cáo gửi chủ nhà `GET /public/bc/{code}`: đúng như chủ nhà sẽ thấy.
class NtPublicReport {
  const NtPublicReport({
    required this.company,
    required this.regions,
    required this.verified,
    required this.phone,
    required this.portfolio,
    required this.project,
    required this.address,
    required this.kind,
    required this.status,
    required this.progress,
    required this.days,
    required this.logs,
    required this.total,
    required this.note,
    required this.takenAt,
    required this.gps,
    required this.lat,
    required this.lng,
    required this.logAddress,
    required this.photos,
    required this.videos,
    required this.earlier,
  });

  factory NtPublicReport.fromJson(Json json) => NtPublicReport(
    company: _text(json, 'company'),
    regions: _text(json, 'regions'),
    verified: json['verified'] == true,
    phone: _text(json, 'phone'),
    portfolio: _text(json, 'portfolio'),
    project: _text(json, 'project'),
    address: _text(json, 'address'),
    kind: _text(json, 'kind'),
    status: NtStatus.fromApi(_text(json, 'status')),
    progress: json.intOrNull('progress') ?? 0,
    days: json.intOrNull('days') ?? 1,
    logs: json.intOrNull('logs') ?? 0,
    total: json.intOrNull('total') ?? 0,
    note: _text(json, 'note'),
    takenAt: json.time('taken_at'),
    gps: json['gps'] == true,
    lat: json.doubleOrNull('lat'),
    lng: json.doubleOrNull('lng'),
    logAddress: _text(json, 'log_address'),
    photos: json.strings('photos'),
    videos: json.intOrNull('videos') ?? 0,
    earlier: json.listOf('earlier', NtPublicLog.fromJson),
  );

  final String company;
  final String regions;
  final bool verified;
  final String phone;

  /// Hồ sơ năng lực `/nt/<mã>` (tương đối).
  final String portfolio;
  final String project;
  final String address;
  final String kind;
  final NtStatus status;
  final int progress;

  /// Ngày thi công thứ mấy.
  final int days;

  /// Số nhật ký của dự án.
  final int logs;

  /// Số ảnh của dự án.
  final int total;
  final String note;
  final DateTime takenAt;
  final bool gps;
  final double? lat;
  final double? lng;

  /// Địa chỉ in trên ảnh.
  final String logAddress;

  /// Đường dẫn công khai của ảnh (tương đối, `/api/v1/public/bc/..`).
  final List<String> photos;
  final int videos;

  /// Nhật ký trước đây, mới trước.
  final List<NtPublicLog> earlier;
}
