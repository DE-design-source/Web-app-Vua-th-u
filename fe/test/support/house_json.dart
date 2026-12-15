/// JSON hồ sơ (`house`) đúng như máy chủ Vua Thầu trả.
library;

import 'fakes.dart';

/// Một hồ sơ (`house`) như máy chủ trả; [status] là mã của máy chủ ("nhap", "cho_duyet"...).
Map<String, Object?> dossierJson({
  int id = 12,
  String status = 'nhap',
  String address = '12 Lê Lợi, Đà Nẵng',
  String kind = '',
  int? floors,
}) => {
  'id': id,
  'ctv_id': 7,
  'ctv_name': 'Nguyễn Văn A',
  'status': status,
  'address': address,
  'lat': null,
  'lng': null,
  'contractor_name': '',
  'contractor_phone': '',
  'floors': floors,
  'kind': kind,
  'stage': '',
  'note': '',
  'dup': '',
  'amount': 0,
  'ai_state': 'xong',
  'batch_id': null,
  'created_at': '2026-12-01T09:00:00+07:00',
  'source': 'app',
  'dup_of': null,
  'submitted_at': null,
  'province': '',
  'scope': '',
  'scope_ai': '',
  'province_name': '',
  'cover_id': null,
  'photos_total': 6,
  'photos_valid': 5,
  'vip': false,
};

Map<String, Object?> detailJson({
  String status = 'nhap',
  bool editable = true,
  String kind = '',
  int? floors,
  String? editUntil,
}) => {
  'house': dossierJson(status: status, kind: kind, floors: floors),
  'photos': [
    {
      'id': 101,
      'house_id': 12,
      'exif_time': '2026-12-01 09:00',
      'ai_time': '',
      'lat': 16.0,
      'lng': 108.0,
      'address': '',
      'is_site': null,
      'dup_of': null,
      'problems': ['Không có vị trí'],
      'masked': 0,
      'cover_score': 0,
    },
  ],
  'videos': <Object>[],
  'logs': <Object>[],
  'steps': [
    {
      'title': 'Tải ảnh lên',
      'who': 'Cộng tác viên',
      'state': 'done',
      'at': '',
      'hint': '',
    },
  ],
  'checklist': [
    {
      'key': 'contractor_name',
      'label': 'Tên nhà thầu',
      'ok': false,
      'message': 'Thiếu tên nhà thầu',
    },
  ],
  'todo': ['Thiếu tên nhà thầu'],
  'bad_fields': null,
  'issues': null,
  'ai_fields': null,
  'valid': 0,
  'pay': 0,
  'pay_scope': <String, Object?>{},
  'video_bonus': 10000,
  'editable': editable,
  'edit_until': editUntil,
  'queue_left': 0,
  'journal': null,
};

const List<Map<String, Object?>> tabsJson = [
  {'key': '', 'label': 'Tất cả', 'count': 1},
  {'key': 'can_lam', 'label': 'Cần xử lý', 'count': 1},
];

/// `GET /ctv/home`: mục lọc, tiền và hồ sơ.
Map<String, Object?> homeJson({
  List<Map<String, Object?>>? rows,
  List<Map<String, Object?>> tabs = tabsJson,
}) => {
  'rows': rows ?? [dossierJson()],
  'tabs': tabs,
  'total': 1,
  'money': moneyJson,
  'todo': 1,
};
