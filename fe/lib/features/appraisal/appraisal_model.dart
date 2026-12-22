import 'package:buildmap/core/utils/json_reader.dart';

/// Một tiêu chí chấm, như "Vệ Sinh Công Trình"; [key] do máy chủ đặt, không đổi.
class AppraisalCriterionModel {
  const AppraisalCriterionModel({required this.key, required this.label});

  factory AppraisalCriterionModel.fromJson(Json json) =>
      AppraisalCriterionModel(key: json.str('key'), label: json.str('label'));

  final String key;
  final String label;
}

/// Phiếu thẩm định của chính mình cho một hồ sơ: `GET /houses/{id}/appraisal`.
class AppraisalModel {
  const AppraisalModel({
    required this.criteria,
    required this.maxStars,
    required this.scores,
    required this.note,
    this.updatedAt,
    this.na = const {},
  });

  /// [scores] chỉ giữ tiêu chí đã chấm, số sao trong 1..[maxStars]; khoá lạ bỏ qua.
  factory AppraisalModel.fromJson(Json json) {
    final criteria = json.listOf('criteria', AppraisalCriterionModel.fromJson);
    final maxStars = json.intOrNull('max_stars') ?? defaultMaxStars;
    // tiêu chí không áp dụng (slide 23): hồ sơ chỉ chụp ngoài không chấm bê tông, MEP, sàn, trần
    final na = json.strings('na').toSet();
    final keys = {
      for (final c in criteria)
        if (!na.contains(c.key)) c.key,
    };
    final raw = json.objectOrNull('scores') ?? const <String, dynamic>{};
    return AppraisalModel(
      criteria: criteria,
      maxStars: maxStars,
      scores: {
        for (final MapEntry(:key, :value) in raw.entries)
          if (keys.contains(key) &&
              value is num &&
              value >= 1 &&
              value <= maxStars)
            key: value.toInt(),
      },
      note: json['note'] is String ? json.str('note') : '',
      updatedAt: json.timeOrNull('updated_at'),
      na: na,
    );
  }

  static const int defaultMaxStars = 4;

  /// Ghi chú tối đa (máy chủ cắt bớt phần dư).
  static const int maxNote = 2000;

  final List<AppraisalCriterionModel> criteria;
  final int maxStars;
  final Map<String, int> scores;
  final String note;

  /// null: chưa lưu phiếu lần nào.
  final DateTime? updatedAt;

  /// Khoá tiêu chí không áp dụng cho hồ sơ này (theo loại chụp): không chấm, không tính điểm.
  final Set<String> na;

  /// Tiêu chí được chấm (bỏ [na]).
  List<AppraisalCriterionModel> get applicable => [
    for (final c in criteria)
      if (!na.contains(c.key)) c,
  ];

  bool get isSaved => updatedAt != null;
}

/// Kết quả lưu phiếu: phiếu mới và câu báo của máy chủ.
class AppraisalSavedModel {
  const AppraisalSavedModel({required this.appraisal, required this.message});

  /// Máy chủ gửi `{message, appraisal: {...}}`; cũng nhận phiếu nằm thẳng trong `data`.
  factory AppraisalSavedModel.fromJson(Json json) {
    final message = json['message'];
    return AppraisalSavedModel(
      appraisal: AppraisalModel.fromJson(
        json.objectOrNull('appraisal') ?? json,
      ),
      message: message is String && message.isNotEmpty
          ? message
          : defaultMessage,
    );
  }

  static const String defaultMessage = 'Đã lưu thẩm định.';

  final AppraisalModel appraisal;
  final String message;
}
