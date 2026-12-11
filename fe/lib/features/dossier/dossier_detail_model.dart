import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/core/utils/json_reader.dart';
import 'package:buildmap/features/dossier/dossier_model.dart';
import 'package:buildmap/features/dossier/dossier_review_model.dart';

export 'package:buildmap/features/dossier/dossier_review_model.dart';

class DossierFields {
  const DossierFields({
    required this.address,
    required this.contractorName,
    required this.contractorPhone,
    required this.floors,
    required this.stage,
  });

  factory DossierFields.fromJson(Json json) => DossierFields(
    address: json.str('address'),
    contractorName: json.str('contractor_name'),
    contractorPhone: json.str('contractor_phone'),
    floors: json.intOrNull('floors'),
    stage: json.str('stage'),
  );

  final String address;
  final String contractorName;
  final String contractorPhone;
  final int? floors;
  final String stage;

  Map<String, Object?> toJson() => {
    'address': address,
    'contractor_name': contractorName,
    'contractor_phone': contractorPhone,
    'floors': floors,
    'stage': stage,
  };

  @override
  bool operator ==(Object other) =>
      other is DossierFields &&
      other.address == address &&
      other.contractorName == contractorName &&
      other.contractorPhone == contractorPhone &&
      other.floors == floors &&
      other.stage == stage;

  @override
  int get hashCode =>
      Object.hash(address, contractorName, contractorPhone, floors, stage);
}

/// Chuỗi của [key], thiếu hoặc sai kiểu thì rỗng (trường máy chủ có thể chưa có).
String _text(Json json, String key) {
  final value = json[key];
  return value is String ? value : '';
}

class DossierPhotoModel {
  const DossierPhotoModel({
    required this.id,
    required this.takenAt,
    required this.address,
    required this.problems,
    this.lat,
    this.lng,
  });

  /// Giờ chụp: EXIF, không có thì giờ AI đọc trên ảnh (như app cũ).
  factory DossierPhotoModel.fromJson(Json json) => DossierPhotoModel(
    id: json.integer('id'),
    takenAt:
        parseVietnamMinute(json.str('exif_time')) ??
        parseVietnamMinute(_text(json, 'ai_time')),
    address: json.str('address'),
    problems: json.strings('problems'),
    lat: json.doubleOrNull('lat'),
    lng: json.doubleOrNull('lng'),
  );

  final int id;
  final DateTime? takenAt;
  final String address;
  final List<String> problems;
  final double? lat;
  final double? lng;
}

class DossierVideoModel {
  const DossierVideoModel({
    required this.id,
    required this.size,
    required this.url,
  });

  factory DossierVideoModel.fromJson(Json json) => DossierVideoModel(
    id: json.integer('id'),
    size: json.integer('size'),
    url: json.str('src'),
  );

  final int id;
  final int size;
  final String url;
}

class DossierDetailModel {
  const DossierDetailModel({
    required this.dossier,
    required this.fields,
    required this.duplicateWarning,
    required this.photos,
    required this.videos,
    required this.steps,
    required this.logs,
    required this.checklist,
    required this.validPhotos,
    required this.estimatedAmount,
    required this.editable,
    this.aiFields = const {},
    this.badFields = const {},
    this.issues = const [],
    this.todo = const [],
    this.aiFailed = false,
    this.provinceName = '',
    this.lat,
    this.lng,
  });

  factory DossierDetailModel.fromJson(Json json) {
    final dossier = json.object('house');
    return DossierDetailModel(
      dossier: DossierModel.fromJson(dossier),
      fields: DossierFields.fromJson(dossier),
      duplicateWarning: dossier.str('dup'),
      photos: json.listOf('photos', DossierPhotoModel.fromJson),
      videos: json.listOf('videos', DossierVideoModel.fromJson),
      steps: json.listOf('steps', DossierStepModel.fromJson),
      logs: json.listOf('logs', DossierLogModel.fromJson),
      checklist: json.listOf('checklist', DossierCheckModel.fromJson),
      validPhotos: json.integer('valid'),
      estimatedAmount: json.integer('pay'),
      editable: json.flag('editable'),
      aiFields: {for (final f in json.strings('ai_fields')) fieldFromApi(f)},
      badFields: {for (final f in json.strings('bad_fields')) fieldFromApi(f)},
      issues: json.listOf('issues', DossierIssueModel.fromJson),
      todo: json.strings('todo'),
      aiFailed: dossier['ai_state'] == 'loi',
      provinceName: _text(dossier, 'province_name'),
      lat: dossier.doubleOrNull('lat'),
      lng: dossier.doubleOrNull('lng'),
    );
  }

  final DossierModel dossier;
  final DossierFields fields;
  final String duplicateWarning;
  final List<DossierPhotoModel> photos;
  final List<DossierVideoModel> videos;
  final List<DossierStepModel> steps;
  final List<DossierLogModel> logs;
  final List<DossierCheckModel> checklist;
  final int validPhotos;
  final int estimatedAmount;
  final bool editable;

  /// Ô còn giữ nguyên giá trị AI đọc trên ảnh (khoá trong app: "address", "contractorName"...).
  final Set<String> aiFields;

  /// Ô có giá trị sai dạng (vd SĐT nhà thầu), khoá như [aiFields].
  final Set<String> badFields;
  final List<DossierIssueModel> issues;

  /// Các mục còn thiếu trước khi gửi duyệt (máy chủ đã viết sẵn câu).
  final List<String> todo;

  /// AI chưa đọc được chữ trên ảnh lần này (`ai_state` = "loi").
  final bool aiFailed;

  /// Tỉnh, thành (34 tỉnh từ 1/7/2025) máy chủ gán theo toạ độ, địa chỉ.
  final String provinceName;
  final double? lat;
  final double? lng;

  /// Ô thông tin còn thiếu, sai (mục ảnh hiện riêng ở dòng "Cần thêm n ảnh đạt").
  List<String> get fieldsTodo => editable
      ? [
          for (final c in checklist)
            if (!c.ok && c.key != 'anh')
              c.message.isNotEmpty ? c.message : c.label,
        ]
      : const [];

  /// AI không thấy lỗi ảnh và không thiếu ô nào.
  bool get clean => issues.isEmpty && fieldsTodo.isEmpty;

  /// Link Google Maps của công trình; null khi chưa có toạ độ.
  String? get mapUrl {
    final (la, ln) = (lat, lng);
    if (la == null || ln == null) return null;
    return 'https://www.google.com/maps/search/?api=1&query=$la,$ln';
  }
}
