import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/utils/json_reader.dart';

/// Một hồ sơ (`house` của máy chủ); [status] đã đổi sang mã trong app.
class DossierModel {
  const DossierModel({
    required this.id,
    required this.code,
    required this.status,
    required this.address,
    required this.stage,
    required this.amount,
    required this.coverPhotoId,
    required this.photosTotal,
    required this.photosValid,
    required this.createdAt,
    required this.submittedAt,
    required this.note,
    this.aiReading = false,
  });

  factory DossierModel.fromJson(Json json) {
    final id = json.integer('id');
    return DossierModel(
      id: id,
      code: dossierCode(id),
      status: statusFromApi(json.str('status')),
      address: json.str('address'),
      stage: json.str('stage'),
      amount: json.integer('amount'),
      coverPhotoId: json.intOrNull('cover_id'),
      photosTotal: json.intOrNull('photos_total') ?? 0,
      photosValid: json.intOrNull('photos_valid') ?? 0,
      createdAt: json.time('created_at'),
      submittedAt: json.timeOrNull('submitted_at'),
      note: json.str('note'),
      aiReading: json['ai_state'] == 'dang_doc',
    );
  }

  final int id;
  final String code;
  final String status;
  final String address;
  final String stage;
  final int amount;
  final int? coverPhotoId;
  final int photosTotal;
  final int photosValid;
  final DateTime createdAt;
  final DateTime? submittedAt;
  final String note;

  /// AI của máy chủ đang đọc ảnh (thông tin còn có thể tự điền thêm).
  final bool aiReading;
}

class DossierTabModel {
  const DossierTabModel({
    required this.key,
    required this.label,
    required this.count,
  });

  factory DossierTabModel.fromJson(Json json) => DossierTabModel(
    key: tabFromApi(json.str('key')),
    label: json.str('label'),
    count: json.integer('count'),
  );

  final String key;
  final String label;
  final int count;
}

/// `GET /ctv/home?tab=`: các mục lọc, tiền và hồ sơ của mục đang chọn.
class DossierSummaryModel {
  const DossierSummaryModel({
    required this.tabs,
    required this.todo,
    required this.money,
  });

  factory DossierSummaryModel.fromJson(Json json) => DossierSummaryModel(
    tabs: json.listOf('tabs', DossierTabModel.fromJson),
    todo: json.integer('todo'),
    money: MoneyModel.fromJson(json.object('money')),
  );

  final List<DossierTabModel> tabs;
  final int todo;
  final MoneyModel money;
}

class DossierHomeModel {
  const DossierHomeModel({
    required this.summary,
    required this.items,
    this.hasMore = false,
  });

  factory DossierHomeModel.fromJson(Json json) => DossierHomeModel(
    summary: DossierSummaryModel.fromJson(json),
    items: json.listOf('rows', DossierModel.fromJson),
    hasMore: json['has_more'] == true,
  );

  final DossierSummaryModel summary;
  final List<DossierModel> items;

  /// Còn hồ sơ sau trang này (máy chủ trả mỗi lần tối đa 500).
  final bool hasMore;
}

/// Kết quả tải ảnh, video lên; [messages] là lý do các file không nhận được.
/// [dossierId] null: máy chủ không tạo hồ sơ vì không ảnh nào đạt.
class UploadResultModel {
  const UploadResultModel({
    required this.dossierId,
    required this.added,
    required this.messages,
    this.message = '',
  });

  factory UploadResultModel.fromJson(Json json) => UploadResultModel(
    dossierId: json.intOrNull('house_id'),
    added: json.intOrNull('added') ?? 0,
    messages: json.strings('messages'),
    message: json['message'] is String ? json['message'] as String : '',
  );

  final int? dossierId;
  final int added;
  final List<String> messages;
  final String message;
}
