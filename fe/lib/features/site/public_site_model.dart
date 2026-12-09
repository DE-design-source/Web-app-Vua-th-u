import 'package:buildmap/core/utils/json_reader.dart';

/// Ảnh của công trình công khai (đã che SĐT).
class PublicPhotoModel {
  const PublicPhotoModel({required this.path, required this.time});

  factory PublicPhotoModel.fromJson(Json json) =>
      PublicPhotoModel(path: json.str('url'), time: _text(json, 'time'));

  final String path;

  /// Giờ chụp `YYYY-MM-DD HH:MM`.
  final String time;
}

/// Chi tiết công trình `/public/projects/{id}`: không SĐT nhà thầu, không CTV.
class PublicSiteDetailModel {
  const PublicSiteDetailModel({
    required this.id,
    required this.address,
    required this.provinceName,
    required this.stage,
    required this.contractor,
    required this.photos,
    this.floors,
    this.takenAt,
    this.lat,
    this.lng,
  });

  factory PublicSiteDetailModel.fromJson(Json json) => PublicSiteDetailModel(
    id: json.integer('id'),
    address: _text(json, 'address'),
    provinceName: _text(json, 'province_name'),
    stage: _text(json, 'stage'),
    contractor: _text(json, 'contractor'),
    photos: json.listOf('photos', PublicPhotoModel.fromJson),
    floors: json.intOrNull('floors'),
    takenAt: json.timeOrNull('at'),
    lat: json.doubleOrNull('lat'),
    lng: json.doubleOrNull('lng'),
  );

  final int id;
  final String address;
  final String provinceName;
  final String stage;
  final String contractor;
  final List<PublicPhotoModel> photos;
  final int? floors;
  final DateTime? takenAt;
  final double? lat;
  final double? lng;
}

/// Chuỗi có thể thiếu hoặc null: về rỗng.
String _text(Json json, String key) => switch (json[key]) {
  final String value => value,
  _ => '',
};
