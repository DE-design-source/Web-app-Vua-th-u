import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/core/utils/json_reader.dart';

/// Một công trình (hồ sơ) trong danh sách thẩm định: `GET /sale/projects`.
class AppraisalProjectModel {
  const AppraisalProjectModel({
    required this.id,
    required this.address,
    required this.province,
    required this.provinceName,
    required this.stage,
    required this.contractorName,
    required this.contractorPhone,
    required this.photos,
    this.lat,
    this.lng,
    this.floors,
    this.at,
    this.coverId,
    this.dist,
    this.isAppraised = false,
  });

  /// Thiếu `appraised` (máy chủ cũ) coi là chưa chấm.
  factory AppraisalProjectModel.fromJson(Json json) => AppraisalProjectModel(
    id: json.integer('id'),
    address: _text(json, 'address'),
    province: _text(json, 'province'),
    provinceName: _text(json, 'province_name'),
    stage: _text(json, 'stage'),
    contractorName: _text(json, 'contractor_name'),
    contractorPhone: _text(json, 'contractor_phone'),
    photos: json.intOrNull('photos') ?? 0,
    lat: json.doubleOrNull('lat'),
    lng: json.doubleOrNull('lng'),
    floors: json.intOrNull('floors'),
    at: json.timeOrNull('at'),
    coverId: json.intOrNull('cover_id'),
    dist: json.intOrNull('dist'),
    isAppraised: json['appraised'] == true,
  );

  static String _text(Json json, String key) {
    final value = json[key];
    return value is String ? value.trim() : '';
  }

  final int id;
  final String address;
  final String province;
  final String provinceName;
  final String stage;
  final String contractorName;

  /// Số điện thoại nhà thầu, máy chủ đã che bớt.
  final String contractorPhone;
  final int photos;
  final double? lat;
  final double? lng;
  final int? floors;
  final DateTime? at;
  final int? coverId;

  /// Cách vị trí đang đứng (mét); chỉ có khi quét quanh tôi (`lat`, `lng`, `r`).
  final int? dist;

  /// Mình đã lưu phiếu thẩm định cho công trình này.
  final bool isAppraised;

  String get code => dossierCode(id);

  AppraisalProjectModel appraised() => AppraisalProjectModel(
    id: id,
    address: address,
    province: province,
    provinceName: provinceName,
    stage: stage,
    contractorName: contractorName,
    contractorPhone: contractorPhone,
    photos: photos,
    lat: lat,
    lng: lng,
    floors: floors,
    at: at,
    coverId: coverId,
    dist: dist,
    isAppraised: true,
  );
}

/// Một trang danh sách: `{rows, found, page, pages}`, 30 dòng mỗi trang.
class AppraisalProjectPageModel {
  const AppraisalProjectPageModel({
    required this.items,
    required this.found,
    required this.page,
    required this.pages,
  });

  factory AppraisalProjectPageModel.fromJson(Json json) {
    final page = json.intOrNull('page') ?? 1;
    return AppraisalProjectPageModel(
      items: json.listOf('rows', AppraisalProjectModel.fromJson),
      found: json.intOrNull('found') ?? 0,
      page: page,
      pages: json.intOrNull('pages') ?? page,
    );
  }

  final List<AppraisalProjectModel> items;
  final int found;
  final int page;
  final int pages;

  bool get hasMore => page < pages;
}

/// Ảnh của công trình; [time] là giờ chụp "YYYY-MM-DD HH:MM" (giờ Việt Nam), có thể rỗng.
class AppraisalPhotoModel {
  const AppraisalPhotoModel({
    required this.id,
    required this.time,
    this.lat,
    this.lng,
  });

  factory AppraisalPhotoModel.fromJson(Json json) => AppraisalPhotoModel(
    id: json.integer('id'),
    time: json['time'] is String ? json.str('time') : '',
    lat: json.doubleOrNull('lat'),
    lng: json.doubleOrNull('lng'),
  );

  final int id;
  final String time;
  final double? lat;
  final double? lng;

  /// Giờ chụp (UTC); null khi máy chủ không có hoặc sai dạng.
  DateTime? get takenAt => parseVietnamMinute(time);
}

/// Chi tiết công trình: `GET /sale/projects/{id}` (dòng danh sách + `photo_list`, `appraiser_photos`).
class AppraisalProjectDetailModel {
  const AppraisalProjectDetailModel({
    required this.project,
    required this.photos,
    this.appraiserPhotos = const [],
  });

  factory AppraisalProjectDetailModel.fromJson(Json json) =>
      AppraisalProjectDetailModel(
        project: AppraisalProjectModel.fromJson(json),
        photos: json.listOf('photo_list', AppraisalPhotoModel.fromJson),
        appraiserPhotos: json['appraiser_photos'] is List
            ? json.listOf('appraiser_photos', AppraisalPhotoModel.fromJson)
            : const [],
      );

  final AppraisalProjectModel project;
  final List<AppraisalPhotoModel> photos;

  /// Ảnh thẩm định viên chụp tại công trình (máy chủ cũ không có trường này: rỗng).
  final List<AppraisalPhotoModel> appraiserPhotos;
}
