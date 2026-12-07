import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/utils/json_reader.dart';

/// Tình trạng dự án: `dang_thi_cong` | `hoan_thanh` của máy chủ.
enum NtStatus {
  dangThiCong('dang_thi_cong'),
  hoanThanh('hoan_thanh');

  const NtStatus(this.apiValue);

  final String apiValue;

  /// Giá trị lạ coi như đang thi công (như app cũ).
  static NtStatus fromApi(String value) =>
      value == hoanThanh.apiValue ? hoanThanh : dangThiCong;
}

/// Hồ sơ công ty của nhà thầu, kèm cài đặt "Logo trên ảnh".
class NtProfile {
  const NtProfile({
    required this.company,
    required this.specialties,
    required this.regions,
    required this.years,
    required this.verified,
    required this.rating,
    required this.reviews,
    required this.views,
    required this.brand,
    required this.hasLogo,
    required this.logoSize,
    required this.showBadge,
  });

  factory NtProfile.fromJson(Json json) => NtProfile(
    company: json.str('company'),
    specialties: json.strings('specialties'),
    regions: json.str('regions'),
    years: json.integer('years'),
    verified: json.flag('verified'),
    rating: json.doubleOrNull('rating') ?? 0,
    reviews: json.intOrNull('reviews') ?? 0,
    views: json.intOrNull('views') ?? 0,
    brand: json['brand'] is String ? json.str('brand') : '',
    hasLogo: json['has_logo'] == true,
    logoSize: json.intOrNull('logo_size') ?? 2,
    showBadge: json['show_badge'] != false,
  );

  final String company;
  final List<String> specialties;
  final String regions;
  final int years;
  final bool verified;
  final double rating;
  final int reviews;
  final int views;

  /// Tên thương hiệu in trên ảnh khi chưa có logo.
  final String brand;
  final bool hasLogo;

  /// Cỡ logo trên ảnh: 1 nhỏ, 2 vừa, 3 lớn.
  final int logoSize;

  /// Giữ nhãn "Vua Thầu xác minh" trên ảnh.
  final bool showBadge;
}

enum NtMediaKind { photo, video }

/// Ảnh / video của dự án hoặc nhật ký.
class NtMedia {
  const NtMedia({
    required this.id,
    required this.logId,
    required this.projectId,
    required this.kind,
    required this.src,
  });

  factory NtMedia.fromJson(Json json) => NtMedia(
    id: json.integer('id'),
    logId: json.intOrNull('log_id') ?? 0,
    projectId: json.intOrNull('project_id') ?? 0,
    kind: json['kind'] == 'video' ? NtMediaKind.video : NtMediaKind.photo,
    src: json['src'] is String ? json.str('src') : '',
  );

  final int id;

  /// 0: ảnh dự án (form Đăng dự án), không thuộc nhật ký nào.
  final int logId;
  final int projectId;
  final NtMediaKind kind;

  /// Video: đường dẫn có chữ ký (`/api/v1/nt/videos/..`), mở không cần token.
  final String src;

  bool get isVideo => kind == NtMediaKind.video;
}

/// Một nhật ký thi công: ghi chú, giờ chụp, GPS, ảnh / video.
class NtLog {
  const NtLog({
    required this.id,
    required this.projectId,
    required this.note,
    required this.takenAt,
    required this.lat,
    required this.lng,
    required this.address,
    required this.media,
  });

  factory NtLog.fromJson(Json json) => NtLog(
    id: json.integer('id'),
    projectId: json.intOrNull('project_id') ?? 0,
    note: json.str('note'),
    takenAt: json.time('taken_at'),
    lat: json.doubleOrNull('lat'),
    lng: json.doubleOrNull('lng'),
    address: json['address'] is String ? json.str('address') : '',
    media: json.listOf('media', NtMedia.fromJson),
  );

  final int id;
  final int projectId;
  final String note;
  final DateTime takenAt;
  final double? lat;
  final double? lng;
  final String address;
  final List<NtMedia> media;

  bool get hasGps => lat != null && lng != null;
  List<NtMedia> get photos => [
    for (final m in media)
      if (!m.isVideo) m,
  ];
  List<NtMedia> get videos => [
    for (final m in media)
      if (m.isVideo) m,
  ];
}

/// Dự án của nhà thầu (danh sách, chi tiết).
class NtProject {
  const NtProject({
    required this.id,
    required this.name,
    required this.address,
    required this.province,
    required this.ward,
    required this.street,
    required this.kind,
    required this.status,
    required this.progress,
    required this.startedOn,
    required this.finishedOn,
    required this.lat,
    required this.lng,
    required this.logs,
    required this.photos,
    required this.videos,
    required this.lastLog,
    required this.cover,
    required this.coverUrl,
    required this.houseId,
  });

  factory NtProject.fromJson(Json json) => NtProject(
    id: json.integer('id'),
    name: json.str('name'),
    address: json.str('address'),
    province: _text(json, 'province'),
    ward: _text(json, 'ward'),
    street: _text(json, 'street'),
    kind: _text(json, 'kind'),
    status: NtStatus.fromApi(json.str('status')),
    progress: json.intOrNull('progress') ?? 0,
    startedOn: json.timeOrNull('started_on'),
    finishedOn: json.timeOrNull('finished_on'),
    lat: json.doubleOrNull('lat'),
    lng: json.doubleOrNull('lng'),
    logs: json.intOrNull('logs') ?? 0,
    photos: json.intOrNull('photos') ?? 0,
    videos: json.intOrNull('videos') ?? 0,
    lastLog: json.timeOrNull('last_log'),
    cover: json.intOrNull('cover'),
    coverUrl: _text(json, 'cover_url'),
    houseId: json.intOrNull('house_id'),
  );

  static String _text(Json json, String key) => switch (json[key]) {
    null => '',
    final String value => value,
    _ => throw const ApiException.badData(),
  };

  final int id;
  final String name;
  final String address;
  final String province;
  final String ward;
  final String street;
  final String kind;
  final NtStatus status;
  final int progress;
  final DateTime? startedOn;
  final DateTime? finishedOn;
  final double? lat;
  final double? lng;
  final int logs;
  final int photos;
  final int videos;
  final DateTime? lastLog;

  /// Ảnh bìa của nhà thầu (`/nt/photos/{id}`, cần token).
  final int? cover;

  /// Ảnh bìa công khai lấy từ hồ sơ CTV khi dự án chưa có ảnh (đường dẫn tương đối).
  final String coverUrl;

  /// Dự án tạo từ công trình CTV đã chụp; null: nhà thầu tự đăng.
  final int? houseId;

  bool get isDone => status == NtStatus.hoanThanh;
  bool get hasLocation => lat != null && lng != null;
}
