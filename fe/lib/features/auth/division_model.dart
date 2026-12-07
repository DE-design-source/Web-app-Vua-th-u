import 'package:buildmap/core/utils/json_reader.dart';

/// Tỉnh / thành và danh sách phường / xã (`GET /geo/divisions`).
class DivisionModel {
  const DivisionModel({required this.name, required this.wards});

  factory DivisionModel.fromJson(Json json) =>
      DivisionModel(name: json.str('name'), wards: json.strings('wards'));

  /// Tên ngắn, vd "TP. Hồ Chí Minh".
  final String name;
  final List<String> wards;
}
