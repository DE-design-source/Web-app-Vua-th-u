import 'dart:convert';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_model.dart';
import 'package:buildmap/features/dossier/shot_model.dart';

abstract interface class DossierRepository {
  Future<DossierHomeModel> home(String tab);
  Future<DossierDetailModel> detail(int id);

  /// `GET /houses/{id}/state`: true khi AI còn đang đọc ảnh (hỏi nhẹ, không tải cả hồ sơ).
  Future<bool> aiReading(int id);
  Future<DossierDetailModel> save(int id, DossierFields fields);
  Future<DossierDetailModel> submit(int id, DossierFields fields);
  Future<UploadResultModel> create(List<ShotModel> shots);
  Future<UploadResultModel> addPhotos(int id, List<ShotModel> shots);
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
  Future<DossierHomeModel> home(String tab) async {
    final key = tabToApi(tab);
    final result = await _api.get(
      '/ctv/home',
      query: {if (key.isNotEmpty) 'tab': key},
    );
    return DossierHomeModel.fromJson(result.map);
  }

  @override
  Future<DossierDetailModel> detail(int id) async =>
      DossierDetailModel.fromJson((await _api.get('/houses/$id')).map);

  @override
  Future<bool> aiReading(int id) async =>
      (await _api.get('/houses/$id/state')).map['ai_state'] == 'dang_doc';

  @override
  Future<DossierDetailModel> save(int id, DossierFields fields) async {
    await _api.put('/houses/$id', {...fields.toJson(), 'submit': false});
    return detail(id);
  }

  /// Máy chủ lưu thông tin rồi mới kiểm tra; chưa đủ điều kiện thì báo lý do.
  @override
  Future<DossierDetailModel> submit(int id, DossierFields fields) async {
    final result = await _api.put('/houses/$id', {
      ...fields.toJson(),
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
    return detail(id);
  }

  @override
  Future<UploadResultModel> create(List<ShotModel> shots) =>
      _uploadShots('/houses', shots);

  @override
  Future<UploadResultModel> addPhotos(int id, List<ShotModel> shots) =>
      _uploadShots('/houses/$id/photos', shots);

  Future<UploadResultModel> _uploadShots(
    String path,
    List<ShotModel> shots,
  ) async {
    final result = await _api.upload(
      path,
      [for (final s in shots) UploadFile(name: s.name, bytes: s.bytes)],
      fields: {
        'meta': jsonEncode([for (final s in shots) s.metaJson()]),
      },
    );
    return UploadResultModel.fromJson(result.map);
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
