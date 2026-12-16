import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/core/utils/json_reader.dart';
import 'package:buildmap/features/dossier/dossier_model.dart';

class DossierFields {
  const DossierFields({
    required this.address,
    required this.contractorName,
    required this.contractorPhone,
    required this.floors,
    required this.stage,
    this.kind = '',
  });

  /// Máy chủ cũ chưa gửi `kind`: coi như chưa chọn.
  factory DossierFields.fromJson(Json json) => DossierFields(
    address: json.str('address'),
    contractorName: json.str('contractor_name'),
    contractorPhone: json.str('contractor_phone'),
    floors: json.intOrNull('floors'),
    stage: json.str('stage'),
    kind: json['kind'] is String ? json.str('kind') : '',
  );

  final String address;
  final String contractorName;
  final String contractorPhone;
  final int? floors;
  final String stage;

  /// Loại công trình (khoá như "nha_pho"); rỗng là chưa chọn.
  final String kind;

  /// Ô còn thiếu để gửi duyệt (khoá ô → lỗi); rỗng là đủ. Lưu nháp không cần.
  Map<String, String> get submitGaps => {
    if (kind.isEmpty) 'kind': 'Chọn loại công trình',
    if ((floors ?? 0) <= 0) 'floors': 'Nhập số tầng',
  };

  Map<String, Object?> toJson() => {
    'address': address,
    'contractor_name': contractorName,
    'contractor_phone': contractorPhone,
    'floors': floors,
    'stage': stage,
    'kind': kind,
  };

  /// Chỉ các ô khác [base] (bản đã tải): ô không gửi thì máy chủ giữ nguyên, không đè giá trị AI vừa điền.
  Map<String, Object?> changedSince(DossierFields base) {
    final old = base.toJson();
    return {
      for (final e in toJson().entries)
        if (old[e.key] != e.value) e.key: e.value,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is DossierFields &&
      other.address == address &&
      other.contractorName == contractorName &&
      other.contractorPhone == contractorPhone &&
      other.floors == floors &&
      other.stage == stage &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(
    address,
    contractorName,
    contractorPhone,
    floors,
    stage,
    kind,
  );
}

/// Câu báo khi chặn gửi duyệt vì thiếu ô trong [DossierFields.submitGaps].
String submitGapMessage(Map<String, String> gaps) =>
    switch ((gaps.containsKey('kind'), gaps.containsKey('floors'))) {
      (true, true) => 'Chọn loại công trình và số tầng trước khi gửi duyệt.',
      (true, false) => 'Chọn loại công trình trước khi gửi duyệt.',
      (false, true) => 'Nhập số tầng trước khi gửi duyệt.',
      (false, false) => '',
    };

class DossierPhotoModel {
  const DossierPhotoModel({
    required this.id,
    required this.takenAt,
    required this.address,
    required this.problems,
  });

  factory DossierPhotoModel.fromJson(Json json) => DossierPhotoModel(
    id: json.integer('id'),
    takenAt: parseVietnamMinute(json.str('exif_time')),
    address: json.str('address'),
    problems: json.strings('problems'),
  );

  final int id;
  final DateTime? takenAt;
  final String address;
  final List<String> problems;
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

class DossierStepModel {
  const DossierStepModel({
    required this.title,
    required this.who,
    required this.state,
    required this.at,
    required this.hint,
  });

  factory DossierStepModel.fromJson(Json json) => DossierStepModel(
    title: json.str('title'),
    who: json.str('who'),
    state: json.str('state'),
    at: json.timeOrNull('at'),
    hint: json.str('hint'),
  );

  final String title;
  final String who;
  final String state;
  final DateTime? at;
  final String hint;
}

class DossierLogModel {
  const DossierLogModel({
    required this.actor,
    required this.action,
    required this.note,
    required this.at,
  });

  factory DossierLogModel.fromJson(Json json) => DossierLogModel(
    actor: json.str('user_name'),
    action: json.str('action'),
    note: json.str('note'),
    at: json.time('at'),
  );

  final String actor;
  final String action;
  final String note;
  final DateTime at;
}

class DossierCheckModel {
  const DossierCheckModel({
    required this.key,
    required this.label,
    required this.ok,
    required this.message,
  });

  factory DossierCheckModel.fromJson(Json json) => DossierCheckModel(
    key: json.str('key'),
    label: json.str('label'),
    ok: json.flag('ok'),
    message: json.str('message'),
  );

  final String key;
  final String label;
  final bool ok;
  final String message;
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
    this.editUntil,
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
      editUntil: json.timeOrNull('edit_until'),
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

  /// Hồ sơ đã gửi: CTV còn thêm / xoá ảnh, video tới lúc này (UTC); null là
  /// không có hoặc đã hết hạn (máy chủ cũ không gửi trường này).
  final DateTime? editUntil;
}
