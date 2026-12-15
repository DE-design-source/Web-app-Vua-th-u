import 'package:buildmap/core/utils/json_reader.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';

/// Công trình CTV đã chụp có bảng hiệu ghi SĐT của nhà thầu (Vua Thầu ghi nhận).
class NtSite {
  const NtSite({
    required this.id,
    required this.address,
    required this.provinceName,
    required this.stage,
    required this.contractor,
    required this.at,
    required this.photos,
    required this.coverUrl,
    required this.lat,
    required this.lng,
  });

  factory NtSite.fromJson(Json json) => NtSite(
    id: json.integer('id'),
    address: json.str('address'),
    provinceName: json['province_name'] is String
        ? json.str('province_name')
        : '',
    stage: json['stage'] is String ? json.str('stage') : '',
    contractor: json['contractor'] is String ? json.str('contractor') : '',
    at: json.timeOrNull('at'),
    photos: json.intOrNull('photos') ?? 0,
    coverUrl: json['cover_url'] is String ? json.str('cover_url') : '',
    lat: json.doubleOrNull('lat'),
    lng: json.doubleOrNull('lng'),
  );

  final int id;
  final String address;
  final String provinceName;
  final String stage;
  final String contractor;

  /// Lúc CTV chụp.
  final DateTime? at;
  final int photos;

  /// Ảnh bìa công khai (đường dẫn tương đối, đã có chữ ký).
  final String coverUrl;
  final double? lat;
  final double? lng;

  bool get hasLocation => lat != null && lng != null;

  /// Tên dự án khi nhận công trình (như máy chủ đặt): phần đầu địa chỉ.
  String get name {
    final first = address.split(',').first.trim();
    return first.isNotEmpty
        ? first
        : 'Công trình HS-${id.toString().padLeft(5, '0')}';
  }
}

class NtStats {
  const NtStats({
    required this.sites,
    required this.projects,
    required this.running,
    required this.done,
    required this.logs,
    required this.views,
  });

  factory NtStats.fromJson(Json json) => NtStats(
    sites: json.intOrNull('sites') ?? 0,
    projects: json.intOrNull('projects') ?? 0,
    running: json.intOrNull('running') ?? 0,
    done: json.intOrNull('done') ?? 0,
    logs: json.intOrNull('logs') ?? 0,
    views: json.intOrNull('views') ?? 0,
  );

  final int sites;
  final int projects;
  final int running;
  final int done;
  final int logs;
  final int views;
}

/// `GET /nt/home`.
class NtHome {
  const NtHome({
    required this.userName,
    required this.phone,
    required this.profile,
    required this.projects,
    required this.sites,
    required this.stats,
  });

  factory NtHome.fromJson(Json json) {
    final user = json.object('user');
    return NtHome(
      userName: user.str('name'),
      phone: user['username'] is String ? user.str('username') : '',
      profile: NtProfile.fromJson(json.object('profile')),
      projects: json.listOf('projects', NtProject.fromJson),
      sites: json.listOf('sites', NtSite.fromJson),
      stats: NtStats.fromJson(json.object('stats')),
    );
  }

  final String userName;

  /// SĐT đăng nhập (`username` của máy chủ).
  final String phone;
  final NtProfile profile;
  final List<NtProject> projects;
  final List<NtSite> sites;
  final NtStats stats;

  /// Tên hiện ở các màn: tên công ty, chưa có thì tên người dùng (bỏ tên chỉ là SĐT).
  String get displayName {
    final company = profile.company.trim();
    if (company.isNotEmpty) return company;
    return ntIsPhoneLike(userName) ? '' : userName.trim();
  }
}

/// `GET /nt/projects/{id}`.
class NtProjectDetail {
  const NtProjectDetail({
    required this.project,
    required this.photos,
    required this.logs,
    required this.days,
  });

  factory NtProjectDetail.fromJson(Json json) => NtProjectDetail(
    project: NtProject.fromJson(json.object('project')),
    photos: json.listOf('photos', NtMedia.fromJson),
    logs: json.listOf('logs', NtLog.fromJson),
    days: json.intOrNull('days') ?? 1,
  );

  final NtProject project;

  /// Ảnh dự án (form Đăng dự án), ảnh bìa trước.
  final List<NtMedia> photos;

  /// Nhật ký, mới trước.
  final List<NtLog> logs;

  /// Ngày thi công thứ mấy (hoặc tổng số ngày nếu đã xong).
  final int days;
}

/// Chi tiết công khai của công trình Vua Thầu ghi nhận (`/public/projects/{id}`).
class NtSiteDetail {
  const NtSiteDetail({
    required this.id,
    required this.address,
    required this.provinceName,
    required this.stage,
    required this.floors,
    required this.contractor,
    required this.at,
    required this.lat,
    required this.lng,
    required this.photos,
  });

  factory NtSiteDetail.fromJson(Json json) => NtSiteDetail(
    id: json.integer('id'),
    address: json['address'] is String ? json.str('address') : '',
    provinceName: json['province_name'] is String
        ? json.str('province_name')
        : '',
    stage: json['stage'] is String ? json.str('stage') : '',
    floors: json.intOrNull('floors'),
    contractor: json['contractor'] is String ? json.str('contractor') : '',
    at: json.timeOrNull('at'),
    lat: json.doubleOrNull('lat'),
    lng: json.doubleOrNull('lng'),
    photos: [
      for (final p in json.listOf('photos', (p) => p['url']))
        if (p is String && p.isNotEmpty) p,
    ],
  );

  final int id;
  final String address;
  final String provinceName;
  final String stage;
  final int? floors;
  final String contractor;

  /// Lúc CTV chụp.
  final DateTime? at;
  final double? lat;
  final double? lng;

  /// Ảnh công khai (đường dẫn tương đối, đã có chữ ký, đã che SĐT).
  final List<String> photos;

  bool get hasLocation => lat != null && lng != null;
}
