import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/features/site/public_site_model.dart';
import 'package:buildmap/features/site/site_model.dart';

abstract interface class SiteRepository {
  Future<SiteMapModel> sites();

  /// Bản đồ công khai, không cần đăng nhập.
  Future<SiteMapModel> publicSites();

  /// Chi tiết một công trình công khai.
  Future<PublicSiteDetailModel> publicSite(int id);

  /// Link đầy đủ của đường dẫn ảnh công khai `/api/v1/public/photos/...`.
  String webUrl(String path);
}

class ApiSiteRepository implements SiteRepository {
  const ApiSiteRepository(this._api, {this._now = _clock});

  final ApiClient _api;
  final DateTime Function() _now;

  static DateTime _clock() => DateTime.now().toUtc();

  @override
  Future<SiteMapModel> sites() async =>
      SiteMapModel.fromJson((await _api.get('/ctv/map')).map);

  @override
  Future<SiteMapModel> publicSites() async =>
      SiteMapModel.fromPublicJson((await _api.get('/public/map')).map, _now());

  @override
  Future<PublicSiteDetailModel> publicSite(int id) async =>
      PublicSiteDetailModel.fromJson(
        (await _api.get('/public/projects/$id')).map,
      );

  @override
  String webUrl(String path) =>
      path.isEmpty || path.startsWith('http') ? path : '${_api.baseUrl}$path';
}
