import 'package:buildmap/core/utils/json_reader.dart';

/// Một kết quả của ô tìm trên bản đồ (`GET /geo/search?q=`): công trình của mình khớp
/// tên nhà thầu / địa chỉ (máy chủ chỉ trả của mình) hoặc địa điểm trên bản đồ.
class SitePlaceModel {
  const SitePlaceModel({
    required this.name,
    required this.lat,
    required this.lng,
    this.sub = '',
    this.isSite = false,
  });

  /// Công trình: tên nhà thầu (không có thì địa chỉ), dòng phụ là địa chỉ.
  factory SitePlaceModel.fromSiteJson(Json json) {
    final contractor = _text(json, 'contractor');
    final address = _text(json, 'address');
    return SitePlaceModel(
      name: contractor.isNotEmpty ? contractor : address,
      sub: contractor.isNotEmpty ? address : '',
      lat: json.number('lat'),
      lng: json.number('lng'),
      isSite: true,
    );
  }

  factory SitePlaceModel.fromPlaceJson(Json json) => SitePlaceModel(
    name: _text(json, 'name'),
    sub: _text(json, 'sub'),
    lat: json.number('lat'),
    lng: json.number('lng'),
  );

  final String name;
  final String sub;
  final double lat;
  final double lng;

  /// Công trình của mình (icon nhà), không phải địa điểm.
  final bool isSite;

  /// Công trình trước, địa điểm sau, giống app cũ.
  static List<SitePlaceModel> listFromJson(Json json) => [
    ...json.listOf('sites', SitePlaceModel.fromSiteJson),
    ...json.listOf('places', SitePlaceModel.fromPlaceJson),
  ];
}

String _text(Json json, String key) => switch (json[key]) {
  final String value => value,
  _ => '',
};
