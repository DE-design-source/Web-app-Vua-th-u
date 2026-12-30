import 'dart:typed_data';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/appraisal/appraisal_model.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';

/// Một dòng `GET /sale/projects` như máy chủ gửi.
Map<String, Object?> saleProjectJson({
  int id = 12,
  String address = '12 Lê Lợi, Hải Châu',
  bool appraised = false,
  int? coverId = 101,
}) => {
  'id': id,
  'address': address,
  'lat': 16.05,
  'lng': 108.2,
  'province': '48',
  'province_name': 'Đà Nẵng',
  'floors': 3,
  'stage': 'Xây phần thô',
  'contractor_name': 'Công ty B',
  'contractor_phone': '0905***789',
  'at': '2026-12-10T09:00:00+07:00',
  'cover_id': coverId,
  'photos': 6,
  'appraised': appraised,
};

const List<Map<String, Object?>> criteriaJson = [
  {'key': 've_sinh', 'label': 'Vệ Sinh Công Trình'},
  {'key': 'be_tong', 'label': 'Độ Nét Bê Tông'},
  {'key': 'an_toan', 'label': 'An Toàn Lao Động'},
];

/// Phiếu của mình như `GET /houses/{id}/appraisal`.
Map<String, Object?> appraisalJson({
  int id = 12,
  Map<String, Object?> scores = const {},
  String note = '',
  String? updatedAt,
}) => {
  'criteria': criteriaJson,
  'max_stars': 4,
  'house_id': id,
  'scores': scores,
  'note': note,
  'updated_at': updatedAt,
};

/// Máy chủ giả có [total] công trình, 30 dòng mỗi trang như máy chủ thật.
class FakeAppraisalRepository implements AppraisalRepository {
  FakeAppraisalRepository({this.total = 3, this.pageSize = 30});

  final int total;
  final int pageSize;
  final List<(String, int)> listCalls = [];
  final List<(Map<String, int>, String)> saves = [];
  final List<(int, String)> transcribes = [];
  final List<AppraisalScoreFilter> filterCalls = [];

  /// Công trình mình đã chấm (lọc Đã chấm / Chưa chấm).
  Set<int> scored = {};

  /// Lời AI chép trả cho lần [transcribe] kế tiếp.
  String spoken = 'Tường nứt chân cột';

  /// Lần gọi kế tiếp báo lỗi này (một lần).
  ApiException? nextError;
  Map<String, Object?> sheet = appraisalJson();

  void _throwPending() {
    final error = nextError;
    nextError = null;
    if (error != null) throw error;
  }

  @override
  Future<AppraisalProjectPageModel> projects({
    String query = '',
    int page = 1,
    AppraisalScoreFilter filter = AppraisalScoreFilter.all,
  }) async {
    listCalls.add((query, page));
    filterCalls.add(filter);
    _throwPending();
    final ids = [
      for (var i = 1; i <= total; i++)
        if ((query.isEmpty || '$i'.contains(query)) &&
            switch (filter) {
              AppraisalScoreFilter.all => true,
              AppraisalScoreFilter.done => scored.contains(i),
              AppraisalScoreFilter.todo => !scored.contains(i),
            })
          i,
    ];
    final start = (page - 1) * pageSize;
    final rows = ids.skip(start).take(pageSize);
    return AppraisalProjectPageModel.fromJson({
      'rows': [
        for (final id in rows)
          saleProjectJson(id: id, appraised: scored.contains(id)),
      ],
      'found': ids.length,
      'page': page,
      'pages': ids.isEmpty ? 1 : (ids.length + pageSize - 1) ~/ pageSize,
    });
  }

  /// Lần gọi [nearby]: (lat, lng, bán kính, lọc).
  final List<(double, double, int, AppraisalScoreFilter)> nearbyCalls = [];

  /// Khoảng cách (mét) của công trình 1..[total] tới chỗ đang đứng; trong bán kính mới trả.
  List<int> nearbyDists = const [320, 1260, 2000];

  @override
  Future<AppraisalProjectPageModel> nearby({
    required double lat,
    required double lng,
    required int radius,
    AppraisalScoreFilter filter = AppraisalScoreFilter.all,
  }) async {
    nearbyCalls.add((lat, lng, radius, filter));
    _throwPending();
    final rows = [
      for (final (i, dist) in nearbyDists.indexed)
        if (dist <= radius &&
            switch (filter) {
              AppraisalScoreFilter.all => true,
              AppraisalScoreFilter.done => scored.contains(i + 1),
              AppraisalScoreFilter.todo => !scored.contains(i + 1),
            })
          {
            ...saleProjectJson(id: i + 1, appraised: scored.contains(i + 1)),
            'dist': dist,
          },
    ];
    return AppraisalProjectPageModel.fromJson({
      'rows': rows,
      'found': rows.length,
      'page': 1,
      'pages': 1,
    });
  }

  /// Ảnh thẩm định viên đã chụp tại công trình (`appraiser_photos`).
  List<Map<String, Object?>> appraiserPhotos = [];

  @override
  Future<AppraisalProjectDetailModel> project(int id) async {
    _throwPending();
    return AppraisalProjectDetailModel.fromJson({
      ...saleProjectJson(id: id),
      'photo_list': [
        {'id': 101, 'time': '2026-12-10 08:30', 'lat': 16.05, 'lng': 108.2},
        {'id': 102, 'time': '', 'lat': null, 'lng': null},
      ],
      'appraiser_photos': appraiserPhotos,
    });
  }

  @override
  Future<AppraisalModel> appraisal(int id) async {
    _throwPending();
    return AppraisalModel.fromJson(sheet);
  }

  @override
  Future<AppraisalSavedModel> save(
    int id, {
    required Map<String, int> scores,
    required String note,
  }) async {
    saves.add((scores, note));
    _throwPending();
    sheet = appraisalJson(
      id: id,
      scores: {
        for (final e in scores.entries)
          if (e.value > 0) e.key: e.value,
      },
      note: note,
      updatedAt: '2026-12-16T10:00:00+07:00',
    );
    return AppraisalSavedModel.fromJson({
      'message': 'Đã lưu thẩm định.',
      'appraisal': sheet,
    });
  }

  @override
  Future<String> transcribe(Uint8List audio, String mime) async {
    transcribes.add((audio.length, mime));
    _throwPending();
    return spoken;
  }

  @override
  String photoUrl(
    int photoId, {
    AppraisalPhotoSize size = AppraisalPhotoSize.full,
  }) => 'http://test/photos/$photoId?size=${size.api}';

  @override
  Map<String, String> get photoHeaders => const {};
}
