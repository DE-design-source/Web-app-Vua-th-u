import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/core/utils/json_reader.dart';

/// Công trình của chính CTV.
class MySiteModel {
  const MySiteModel({
    required this.id,
    required this.lat,
    required this.lng,
    required this.status,
    required this.address,
    required this.lastAt,
    required this.recent,
  });

  factory MySiteModel.fromJson(Json json) => MySiteModel(
    id: json.integer('id'),
    lat: json.number('lat'),
    lng: json.number('lng'),
    status: statusFromApi(json.str('status')),
    address: json.str('address'),
    lastAt:
        parseVietnamDate(json.str('at')) ??
        (throw const ApiException.badData()),
    recent: json.flag('recent'),
  );

  final int id;
  final double lat;
  final double lng;
  final String status;
  final String address;
  final DateTime lastAt;
  final bool recent;
}

/// Công trình CTV khác đã chụp: chỉ có toạ độ; bản đồ công khai có thêm [id] để xem chi tiết.
class OtherSiteModel {
  const OtherSiteModel({
    required this.lat,
    required this.lng,
    required this.recent,
    this.id,
  });

  factory OtherSiteModel.fromJson(Json json) => OtherSiteModel(
    lat: json.number('lat'),
    lng: json.number('lng'),
    recent: json.flag('recent'),
  );

  /// Điểm của bản đồ công khai: mới khi lần chụp gần nhất chưa quá [staleDays] ngày tính tới [now].
  factory OtherSiteModel.fromPublicJson(
    Json json,
    DateTime now,
    int staleDays,
  ) {
    final lastAt = json.timeOrNull('last_at') ?? json.time('at');
    return OtherSiteModel(
      id: json.intOrNull('id'),
      lat: json.number('lat'),
      lng: json.number('lng'),
      recent: !lastAt.isBefore(now.subtract(Duration(days: staleDays))),
    );
  }

  /// Mã công trình công khai; null ở bản đồ của CTV (không xem được chi tiết).
  final int? id;
  final double lat;
  final double lng;

  /// Còn trong hạn chặn chụp trùng.
  final bool recent;
}

class SiteMapModel {
  const SiteMapModel({
    required this.mine,
    required this.others,
    required this.dupDays,
  });

  factory SiteMapModel.fromJson(Json json) => SiteMapModel(
    mine: json.listOf('mine', MySiteModel.fromJson),
    others: json.listOf('others', OtherSiteModel.fromJson),
    dupDays: json.integer('dup_days'),
  );

  /// Bản đồ công khai `/public/map` cho người chưa đăng nhập: không có công trình của tôi.
  factory SiteMapModel.fromPublicJson(Json json, DateTime now) {
    final staleDays = json.integer('stale_days');
    return SiteMapModel(
      mine: const [],
      others: json.listOf(
        'points',
        (p) => OtherSiteModel.fromPublicJson(p, now, staleDays),
      ),
      dupDays: staleDays,
    );
  }

  final List<MySiteModel> mine;
  final List<OtherSiteModel> others;
  final int dupDays;
}
