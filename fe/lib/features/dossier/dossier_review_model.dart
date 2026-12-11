import 'package:buildmap/core/utils/json_reader.dart';

/// Ảnh lỗi máy chủ báo (`issues`): [index] tính từ 1.
class DossierIssueModel {
  const DossierIssueModel({required this.index, required this.problems});

  factory DossierIssueModel.fromJson(Json json) => DossierIssueModel(
    index: json.integer('index'),
    problems: json.strings('problems'),
  );

  final int index;
  final List<String> problems;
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
