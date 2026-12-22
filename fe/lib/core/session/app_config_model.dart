import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/core/utils/json_reader.dart';

class StatusInfo {
  const StatusInfo({required this.label, required this.tone});

  factory StatusInfo.fromJson(Json json) =>
      StatusInfo(label: json.str('ctv_label'), tone: json.str('tone'));

  final String label;
  final String tone;
}

/// Cấu hình chung từ `GET /config`.
class AppConfigModel {
  const AppConfigModel({
    required this.statuses,
    required this.minPhotos,
    required this.maxPhotos,
    required this.maxVideos,
    required this.payMin,
    required this.priceMin,
    required this.priceMore,
    required this.videoBonus,
    required this.maxAgeDays,
    required this.dupDays,
    required this.stages,
    required this.banks,
    this.ntForm = '',
    this.kinds = const {},
    this.aiWait = Duration.zero,
    this.tipsGood = const [],
    this.tipsCare = const [],
  });

  /// `GET /config` của máy chủ Vua Thầu. Số video tối đa, hạn tuổi ảnh và số ngày chặn trùng
  /// máy chủ không gửi: lấy theo giá trị cố định của máy chủ (model.MaxVideos, MaxAgeDays, DupDays mặc định).
  factory AppConfigModel.fromJson(Json json) {
    final minPhotos = json.integer('min_photos');
    final pay = [
      for (final v in json['pay'] as List? ?? const []) (v as num).toInt(),
    ];
    int price(int n) => n < pay.length ? pay[n] : 0;
    return AppConfigModel(
      statuses: {
        for (final e in json.object('statuses').entries)
          if (e.value is Json)
            statusFromApi(e.key): StatusInfo.fromJson(e.value as Json),
      },
      minPhotos: minPhotos,
      maxPhotos: json.integer('max_photos'),
      maxVideos: defaultMaxVideos,
      payMin: json.integer('pay_min'),
      priceMin: price(minPhotos),
      priceMore: price(minPhotos + 1),
      videoBonus: json.intOrNull('video_bonus') ?? 0,
      maxAgeDays: defaultMaxAgeDays,
      dupDays: defaultDupDays,
      stages: json.strings('stages'),
      banks: json.strings('banks'),
      ntForm: json['nt_form'] is String ? json.str('nt_form') : '',
      kinds: {
        for (final k in json.listOf('kinds', (j) => j))
          if (k['key'] is String && k['label'] is String)
            k.str('key'): k.str('label'),
      },
      aiWait: Duration(seconds: json.intOrNull('ai_wait') ?? 0),
      tipsGood:
          json.objectOrNull('appraisal_tips')?.strings('good') ?? const [],
      tipsCare:
          json.objectOrNull('appraisal_tips')?.strings('care') ?? const [],
    );
  }

  static const int defaultMaxVideos = 5;
  static const int defaultMaxAgeDays = 30;
  static const int defaultDupDays = 30;

  final Map<String, StatusInfo> statuses;
  final int minPhotos;
  final int maxPhotos;
  final int maxVideos;
  final int payMin;
  final int priceMin;
  final int priceMore;
  final int videoBonus;
  final int maxAgeDays;
  final int dupDays;
  final List<String> stages;
  final List<String> banks;

  /// Link form đăng ký nhà thầu; rỗng khi máy chủ chưa cấu hình.
  final String ntForm;

  /// Loại công trình máy chủ gửi (`kinds: [{key, label}]`, khoá → nhãn, giữ thứ tự);
  /// rỗng khi máy chủ chưa gửi, app dùng danh sách cố định.
  final Map<String, String> kinds;

  /// Máy chủ chờ AI trả lời tối đa chừng này mỗi lần (`ai_wait`, trang Cấu hình web): app hỏi lại
  /// kết quả AI đọc hồ sơ ít nhất chừng này. Zero khi máy chủ chưa gửi.
  final Duration aiWait;

  /// Câu mẫu ghi chú thẩm định (slide 31, admin sửa ở Cấu hình web): điểm tốt, cần lưu ý.
  final List<String> tipsGood;
  final List<String> tipsCare;

  StatusInfo status(String key) =>
      statuses[key] ?? StatusInfo(label: key, tone: 'draft');
}
