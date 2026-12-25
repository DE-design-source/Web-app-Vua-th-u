import 'dart:typed_data';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/features/appraisal/appraisal_model.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';

/// Cỡ ảnh máy chủ trả: [thumb] cho ô lưới nhỏ, [card] cho ảnh bìa, [full] để xem lớn.
enum AppraisalPhotoSize {
  thumb('thumb'),
  card('card'),
  full('');

  const AppraisalPhotoSize(this.api);

  final String api;
}

/// Lọc theo phiếu của mình (25/12/2026): tất cả, đã chấm, chưa chấm.
enum AppraisalScoreFilter {
  all('', 'Tất cả'),
  done('da', 'Đã chấm'),
  todo('chua', 'Chưa chấm');

  const AppraisalScoreFilter(this.api, this.label);

  final String api;
  final String label;
}

abstract interface class AppraisalRepository {
  /// [query]: địa chỉ, nhà thầu, mã hồ sơ; [page] tính từ 1.
  Future<AppraisalProjectPageModel> projects({
    String query = '',
    int page = 1,
    AppraisalScoreFilter filter = AppraisalScoreFilter.all,
  });

  /// Công trình trong [radius] mét quanh ([lat], [lng]), gần nhất trước, tối đa 100 dòng.
  Future<AppraisalProjectPageModel> nearby({
    required double lat,
    required double lng,
    required int radius,
    AppraisalScoreFilter filter = AppraisalScoreFilter.all,
  });
  Future<AppraisalProjectDetailModel> project(int id);
  Future<AppraisalModel> appraisal(int id);

  /// [scores]: mọi tiêu chí, 0 là bỏ chấm.
  Future<AppraisalSavedModel> save(
    int id, {
    required Map<String, int> scores,
    required String note,
  });

  /// AI chép lời ghi âm [audio] (kiểu [mime]) cho ô ghi chú.
  Future<String> transcribe(Uint8List audio, String mime);

  String photoUrl(
    int photoId, {
    AppraisalPhotoSize size = AppraisalPhotoSize.full,
  });
  Map<String, String> get photoHeaders;
}

/// Thẩm định trên máy chủ Vua Thầu (`/sale/projects`, `/houses/{id}/appraisal`).
class ApiAppraisalRepository implements AppraisalRepository {
  const ApiAppraisalRepository(this._api);

  final ApiClient _api;

  @override
  Future<AppraisalProjectPageModel> projects({
    String query = '',
    int page = 1,
    AppraisalScoreFilter filter = AppraisalScoreFilter.all,
  }) async {
    final q = query.trim();
    final result = await _api.get(
      '/sale/projects',
      query: {
        if (q.isNotEmpty) 'q': q,
        if (page > 1) 'page': '$page',
        if (filter.api.isNotEmpty) 'phieu': filter.api,
      },
    );
    return AppraisalProjectPageModel.fromJson(result.map);
  }

  @override
  Future<AppraisalProjectPageModel> nearby({
    required double lat,
    required double lng,
    required int radius,
    AppraisalScoreFilter filter = AppraisalScoreFilter.all,
  }) async {
    final result = await _api.get(
      '/sale/projects',
      query: {
        'lat': '$lat',
        'lng': '$lng',
        'r': '$radius',
        if (filter.api.isNotEmpty) 'phieu': filter.api,
      },
    );
    return AppraisalProjectPageModel.fromJson(result.map);
  }

  @override
  Future<AppraisalProjectDetailModel> project(int id) async =>
      AppraisalProjectDetailModel.fromJson(
        (await _api.get('/sale/projects/$id')).map,
      );

  @override
  Future<AppraisalModel> appraisal(int id) async =>
      AppraisalModel.fromJson((await _api.get('/houses/$id/appraisal')).map);

  @override
  Future<AppraisalSavedModel> save(
    int id, {
    required Map<String, int> scores,
    required String note,
  }) async => AppraisalSavedModel.fromJson(
    (await _api.put('/houses/$id/appraisal', {
      'scores': scores,
      'note': note,
    })).map,
  );

  @override
  Future<String> transcribe(Uint8List audio, String mime) async {
    final data = (await _api.postBytes(
      '/appraisal/transcribe',
      audio,
      mime,
    )).map;
    return switch (data['text']) {
      final String text => text.trim(),
      _ => '',
    };
  }

  @override
  String photoUrl(
    int photoId, {
    AppraisalPhotoSize size = AppraisalPhotoSize.full,
  }) => _api.uri('/photos/$photoId', {
    if (size.api.isNotEmpty) 'size': size.api,
  }).toString();

  @override
  Map<String, String> get photoHeaders => _api.authHeaders;
}
