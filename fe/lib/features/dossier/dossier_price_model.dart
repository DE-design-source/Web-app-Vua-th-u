import 'package:buildmap/core/utils/json_reader.dart';

/// 1 dòng trong bảng cách tính tiền hồ sơ: "Đủ 5 ảnh đạt" 35.000đ.
class DossierPriceLine {
  const DossierPriceLine({
    required this.label,
    required this.amount,
    required this.base,
  });

  factory DossierPriceLine.fromJson(Json json) => DossierPriceLine(
    label: json.str('label'),
    amount: json.integer('amount'),
    base: json.str('group') == 'base',
  );

  final String label;
  final int amount;

  /// Dòng giá gốc theo số ảnh; các dòng khác là khoản cộng, trừ thêm.
  final bool base;
}

/// `GET /houses/{id}/price`: vì sao hồ sơ được số tiền này, cùng bảng với web admin.
class DossierPriceModel {
  const DossierPriceModel({
    required this.lines,
    required this.total,
    required this.pricedAt,
  });

  factory DossierPriceModel.fromJson(Json json) => DossierPriceModel(
    lines: json.listOf('lines', DossierPriceLine.fromJson),
    total: json.integer('total'),
    pricedAt: json.timeOrNull('priced_at'),
  );

  final List<DossierPriceLine> lines;
  final int total;

  /// Bảng giá lấy lúc gửi duyệt; null khi chưa gửi.
  final DateTime? pricedAt;
}
