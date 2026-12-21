import 'dart:convert';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_model.dart';
import 'package:buildmap/features/dossier/dossier_price_model.dart';
import 'package:buildmap/features/dossier/shot_model.dart';

/// Mã lỗi khi máy chủ đã ghi xong (lưu, gửi duyệt) mà tải lại hồ sơ ngay sau đó lỗi.
const String dossierReloadFailed = 'reload_failed';

abstract interface class DossierRepository {
  /// [offset]: bỏ qua bao nhiêu hồ sơ đầu (nút "Tải thêm"); 0 là trang đầu.
  Future<DossierHomeModel> home(String tab, {int offset = 0});
  Future<DossierDetailModel> detail(int id);

  /// Bảng cách tính tiền hồ sơ.
  Future<DossierPriceModel> price(int id);

  /// [base]: bản đã tải; có thì chỉ gửi ô đã đổi (máy chủ giữ nguyên ô không gửi).
  Future<DossierDetailModel> save(
    int id,
    DossierFields fields, {
    DossierFields? base,
  });
  Future<DossierDetailModel> submit(
    int id,
    DossierFields fields, {
    DossierFields? base,
  });

  /// [requestId]: giữ nguyên khi gửi lại cùng lô (hết giờ chờ), máy chủ trả hồ sơ đã tạo.
  Future<UploadResultModel> create(List<ShotModel> shots, {String requestId});
  Future<UploadResultModel> addPhotos(int id, List<ShotModel> shots);

  /// Máy chủ (AI) kiểm một ảnh trước khi nộp; trả các lỗi, rỗng là đạt.
  Future<List<String>> checkPhoto(ShotModel shot);
  Future<void> deletePhoto(int id, int photoId);
  Future<UploadResultModel> addVideo(int id, UploadFile file);
  Future<void> deleteVideo(int id, int videoId);

  /// [card]: bản 640px cho thẻ, lưới ảnh (tải nhẹ hơn bản 1568px nhiều).
  String photoUrl(int photoId, {bool card = false});
  Uri videoUri(String path);
  Map<String, String> get photoHeaders;
  Future<String> geocode(double lat, double lng);
}

/// Hồ sơ của CTV trên máy chủ Vua Thầu (`/ctv/home`, `/houses/...`).
class ApiDossierRepository implements DossierRepository {
  const ApiDossierRepository(this._api);

  final ApiClient _api;

  @override
  Future<DossierHomeModel> home(String tab, {int offset = 0}) async {
    final key = tabToApi(tab);
    final result = await _api.get(
      '/ctv/home',
      query: {
        if (key.isNotEmpty) 'tab': key,
        if (offset > 0) 'offset': '$offset',
      },
    );
    return DossierHomeModel.fromJson(result.map);
  }

  @override
  Future<DossierDetailModel> detail(int id) async =>
      DossierDetailModel.fromJson((await _api.get('/houses/$id')).map);

  @override
  Future<DossierPriceModel> price(int id) async =>
      DossierPriceModel.fromJson((await _api.get('/houses/$id/price')).map);

  @override
  Future<DossierDetailModel> save(
    int id,
    DossierFields fields, {
    DossierFields? base,
  }) async {
    await _api.put('/houses/$id', {..._body(fields, base), 'submit': false});
    return _detailAfterWrite(id);
  }

  /// Máy chủ lưu thông tin rồi mới kiểm tra; chưa đủ điều kiện thì báo lý do.
  @override
  Future<DossierDetailModel> submit(
    int id,
    DossierFields fields, {
    DossierFields? base,
  }) async {
    final result = await _api.put('/houses/$id', {
      ..._body(fields, base),
      'submit': true,
    });
    final body = result.map;
    if (body['submitted'] != true) {
      throw ApiException(
        body['message'] is String
            ? body['message'] as String
            : 'Hồ sơ chưa gửi được.',
        code: 'not_submitted',
      );
    }
    return _detailAfterWrite(id);
  }

  static Map<String, Object?> _body(
    DossierFields fields,
    DossierFields? base,
  ) => base == null ? fields.toJson() : fields.changedSince(base);

  /// Ghi đã xong: tải lại lỗi thì báo bằng mã [dossierReloadFailed], không như ghi hỏng.
  Future<DossierDetailModel> _detailAfterWrite(int id) async {
    try {
      return await detail(id);
    } on ApiException catch (e) {
      throw ApiException(
        e.message,
        code: dossierReloadFailed,
        status: e.status,
      );
    }
  }

  @override
  Future<UploadResultModel> create(
    List<ShotModel> shots, {
    String requestId = '',
  }) => _uploadShots('/houses', shots, {
    if (requestId.isNotEmpty) 'request_id': requestId,
  });

  @override
  Future<UploadResultModel> addPhotos(int id, List<ShotModel> shots) =>
      _uploadShots('/houses/$id/photos', shots);

  Future<UploadResultModel> _uploadShots(
    String path,
    List<ShotModel> shots, [
    Map<String, String> fields = const {},
  ]) async {
    final result = await _api.upload(
      path,
      [for (final s in shots) UploadFile(name: s.name, bytes: s.bytes)],
      fields: {
        ...fields,
        'meta': jsonEncode([for (final s in shots) s.metaJson()]),
      },
    );
    return UploadResultModel.fromJson(result.map);
  }

  @override
  Future<List<String>> checkPhoto(ShotModel shot) async {
    final result = await _api.upload(
      '/photos/check',
      [UploadFile(name: shot.name, bytes: shot.bytes)],
      fields: {'meta': jsonEncode(shot.metaJson())},
      field: 'file',
    );
    final problems = result.map['problems'];
    return problems is List ? problems.whereType<String>().toList() : const [];
  }

  @override
  Future<void> deletePhoto(int id, int photoId) =>
      _api.delete('/houses/$id/photos/$photoId');

  @override
  Future<UploadResultModel> addVideo(int id, UploadFile file) async =>
      UploadResultModel.fromJson(
        (await _api.upload('/houses/$id/videos', [file])).map,
      );

  @override
  Future<void> deleteVideo(int id, int videoId) =>
      _api.delete('/houses/$id/videos/$videoId');

  @override
  String photoUrl(int photoId, {bool card = false}) =>
      _api.uri('/photos/$photoId', {if (card) 'size': 'card'}).toString();

  /// [path] là `src` máy chủ trả về (`/api/v1/videos/..`), đã có chữ ký.
  @override
  Uri videoUri(String path) => Uri.parse('${_api.baseUrl}$path');

  @override
  Map<String, String> get photoHeaders => _api.authHeaders;

  @override
  Future<String> geocode(double lat, double lng) async {
    final result = await _api.get(
      '/geocode',
      query: {'lat': '$lat', 'lng': '$lng'},
    );
    final address = result.map['address'];
    return address is String ? address : '';
  }
}
