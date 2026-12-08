import 'dart:convert';
import 'dart:typed_data';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/utils/json_reader.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/shared/ui/app_photo.dart';

/// API nhà thầu trên máy chủ Vua Thầu (`/nt/...`).
class ApiContractorRepository implements ContractorRepository {
  ApiContractorRepository(this._api);

  final ApiClient _api;
  Future<List<NtDivision>>? _divisions;

  @override
  Future<NtHome> home() async =>
      NtHome.fromJson((await _api.get('/nt/home')).map);

  @override
  Future<NtSaved<NtProfile>> saveProfile({
    required String company,
    required List<String> specialties,
    required String regions,
    required int years,
  }) async => _profile(
    await _api.put('/nt/profile', {
      'company': company,
      'regions': regions,
      'years': years,
      'specialties': specialties,
    }),
  );

  @override
  Future<List<NtProject>> projects({NtStatus? status}) async {
    final result = await _api.get(
      '/nt/projects',
      query: {if (status != null) 'status': status.apiValue},
    );
    return result.map.listOf('rows', NtProject.fromJson);
  }

  @override
  Future<NtSaved<NtProject>> createProject(NtProjectInput input) async =>
      _project(await _api.post('/nt/projects', input.toJson()));

  @override
  Future<NtProjectDetail> project(int id) async =>
      NtProjectDetail.fromJson((await _api.get('/nt/projects/$id')).map);

  @override
  Future<NtSaved<NtProject>> updateProject(
    int id,
    NtProjectInput input,
  ) async => _project(await _api.put('/nt/projects/$id', input.toJson()));

  @override
  Future<String> deleteProject(int id) async =>
      _message(await _api.delete('/nt/projects/$id'));

  @override
  Future<NtUploadResult> addProjectPhotos(
    int projectId,
    List<UploadFile> files,
  ) async => NtUploadResult.fromJson(
    (await _api.upload('/nt/projects/$projectId/photos', files)).map,
  );

  @override
  Future<NtUploadResult> addLog(
    int projectId, {
    required String note,
    required NtLogMeta meta,
    required List<UploadFile> files,
  }) async {
    final result = await _api.upload(
      '/nt/projects/$projectId/logs',
      files,
      fields: {'note': note, 'meta': jsonEncode(meta.toJson())},
    );
    return NtUploadResult.fromJson(result.map);
  }

  @override
  Future<String> deleteLog(int projectId, int logId) async =>
      _message(await _api.delete('/nt/projects/$projectId/logs/$logId'));

  @override
  Future<NtLink> logReport(int projectId, int logId) async => NtLink.fromJson(
    (await _api.get('/nt/projects/$projectId/logs/$logId/report')).map,
  );

  @override
  Future<NtPublicReport> publicReport(String code) async =>
      NtPublicReport.fromJson((await _api.get('/public/bc/$code')).map);

  @override
  Future<List<NtSite>> sites() async =>
      (await _api.get('/nt/sites')).map.listOf('rows', NtSite.fromJson);

  @override
  Future<NtProject> claimSite(int siteId) async => NtProject.fromJson(
    (await _api.post('/nt/sites/$siteId/claim')).map.object('project'),
  );

  @override
  Future<NtLink> portfolio() async =>
      NtLink.fromJson((await _api.get('/nt/portfolio')).map);

  @override
  Future<NtSaved<NtProfile>> saveBranding({
    required String brand,
    required int size,
    required bool badge,
  }) async => _profile(
    await _api.put('/nt/branding', {
      'brand': brand,
      'size': size,
      'badge': badge,
    }),
  );

  @override
  Future<NtSaved<NtProfile>> uploadLogo(UploadFile file) async =>
      _profile(await _api.upload('/nt/logo', [file], field: 'file'));

  @override
  Future<NtSaved<NtProfile>> deleteLogo() async =>
      _profile(await _api.delete('/nt/logo'));

  @override
  Future<Uint8List> logoBytes() => _api.getBytes('/nt/logo');

  @override
  Future<List<NtExploreItem>> explore({
    String query = '',
    String filter = 'all',
    double? lat,
    double? lng,
    bool public = false,
  }) async {
    final q = query.trim();
    final result = await _api.get(
      public ? '/public/nt/explore' : '/nt/explore',
      query: {
        if (q.isNotEmpty) 'q': q,
        if (filter != 'all') 'filter': filter,
        if (lat != null && lng != null) ...{'lat': '$lat', 'lng': '$lng'},
      },
    );
    return result.map.listOf('items', NtExploreItem.fromJson);
  }

  /// Tải 1 lần mỗi phiên; lỗi thì lần sau tải lại.
  @override
  Future<List<NtDivision>> divisions() => _divisions ??= _loadDivisions();

  Future<List<NtDivision>> _loadDivisions() async {
    try {
      final data = await _api.getJson('/geo/divisions');
      if (data is! List) throw const ApiException.badData();
      return [for (final d in data.whereType<Json>()) NtDivision.fromJson(d)];
    } on ApiException {
      _divisions = null;
      rethrow;
    }
  }

  @override
  Future<String> geocode(double lat, double lng) async {
    final result = await _api.get(
      '/geocode',
      query: {'lat': '$lat', 'lng': '$lng'},
    );
    final address = result.map['address'];
    return address is String ? address : '';
  }

  @override
  Future<NtPlace?> searchPlace(String query) async {
    final result = await _api.get(
      '/public/geo/search',
      query: {'q': query.trim()},
    );
    final places = result.map.listOf('places', NtPlace.fromJson);
    return places.isEmpty ? null : places.first;
  }

  @override
  Future<void> deleteAccount() => _api.delete('/me');

  @override
  String photoUrl(int photoId, {bool small = true}) =>
      _api.uri('/nt/photos/$photoId', {if (small) 'size': 'small'}).toString();

  @override
  Map<String, String> get photoHeaders => _api.authHeaders;

  @override
  AppPhotoSource? coverSource(
    int? cover,
    String coverUrl, {
    bool small = true,
  }) {
    if (cover != null && cover > 0) {
      return AppPhotoSource(photoUrl(cover, small: small), photoHeaders);
    }
    if (coverUrl.isNotEmpty) return AppPhotoSource(webUrl(coverUrl), const {});
    return null;
  }

  @override
  String webUrl(String path) => '${_api.baseUrl}$path';

  @override
  Uri videoUri(String src) => Uri.parse(webUrl(src));

  static NtSaved<NtProfile> _profile(ApiResult result) {
    final body = result.map;
    return NtSaved(
      NtProfile.fromJson(body.object('profile')),
      _text(body['message']),
    );
  }

  static NtSaved<NtProject> _project(ApiResult result) {
    final body = result.map;
    return NtSaved(
      NtProject.fromJson(body.object('project')),
      _text(body['message']),
    );
  }

  static String _message(ApiResult result) {
    final data = result.data;
    return data is Json ? _text(data['message']) : '';
  }

  static String _text(Object? value) => value is String ? value : '';

  @override
  Future<NtSiteDetail> siteDetail(int siteId) async =>
      NtSiteDetail.fromJson((await _api.get('/public/projects/$siteId')).map);
}
