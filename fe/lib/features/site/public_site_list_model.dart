import 'package:buildmap/core/utils/json_reader.dart';

/// Một công trình CTV đã chụp trên bản đồ công khai `/public/map`.
class PublicSitePointModel {
  const PublicSitePointModel({
    required this.id,
    required this.address,
    required this.stage,
    required this.contractor,
    required this.coverUrl,
    this.lastAt,
  });

  factory PublicSitePointModel.fromJson(Json json) => PublicSitePointModel(
    id: json.integer('id'),
    address: _text(json, 'address'),
    stage: _text(json, 'stage'),
    contractor: _text(json, 'contractor'),
    coverUrl: _text(json, 'cover_url'),
    lastAt: json.timeOrNull('last_at') ?? json.timeOrNull('at'),
  );

  final int id;
  final String address;
  final String stage;
  final String contractor;

  /// Đường dẫn ảnh bìa công khai; rỗng khi chưa có.
  final String coverUrl;

  /// Lần chụp gần nhất; null khi máy chủ không gửi.
  final DateTime? lastAt;

  /// Số nhà, tên đường: phần trước hai phần cuối (phường, tỉnh) của địa chỉ.
  String get street {
    final parts = _parts;
    if (parts.isEmpty) return 'Công trình';
    if (parts.length > 2) return parts.sublist(0, parts.length - 2).join(', ');
    return parts.first;
  }

  /// Phường, tỉnh: hai phần cuối của địa chỉ; rỗng khi địa chỉ chỉ có một phần.
  String get area {
    final parts = _parts;
    if (parts.length > 2) return parts.sublist(parts.length - 2).join(', ');
    return parts.length == 2 ? parts.last : '';
  }

  List<String> get _parts => [
    for (final p in address.split(','))
      if (p.trim().isNotEmpty) p.trim(),
  ];
}

/// Danh sách công trình công khai, mới chụp trước.
class PublicSiteListModel {
  const PublicSiteListModel({required this.points, required this.staleDays});

  factory PublicSiteListModel.fromJson(Json json) {
    final stale = json.intOrNull('stale_days') ?? 0;
    final points = json.listOf('points', PublicSitePointModel.fromJson)
      ..sort(_newestFirst);
    return PublicSiteListModel(
      points: points,
      staleDays: stale > 0 ? stale : 30,
    );
  }

  final List<PublicSitePointModel> points;

  /// Quá số ngày này thì công trình cần cập nhật.
  final int staleDays;

  static int _newestFirst(PublicSitePointModel a, PublicSitePointModel b) {
    final x = a.lastAt;
    final y = b.lastAt;
    if (x == null) return y == null ? 0 : 1;
    if (y == null) return -1;
    return y.compareTo(x);
  }
}

String _text(Json json, String key) => switch (json[key]) {
  final String value => value,
  _ => '',
};
