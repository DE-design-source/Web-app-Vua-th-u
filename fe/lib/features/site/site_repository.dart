import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/features/site/public_site_list_model.dart';
import 'package:buildmap/features/site/public_site_model.dart';
import 'package:buildmap/features/site/site_model.dart';
import 'package:buildmap/features/site/site_search_model.dart';

abstract interface class SiteRepository {
  Future<SiteMapModel> sites();

  /// Bản đồ công khai, không cần đăng nhập.
  Future<SiteMapModel> publicSites();

  /// Danh sách công trình công khai `/public/map` (Trang chủ của khách), mới chụp trước.
  Future<PublicSiteListModel> publicList();

  /// Chi tiết một công trình công khai.
  Future<PublicSiteDetailModel> publicSite(int id);

  /// Tìm địa điểm / công trình để khoanh vùng trên bản đồ.
  Future<List<SitePlaceModel>> searchPlaces(String query);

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
  Future<PublicSiteListModel> publicList() async =>
      PublicSiteListModel.fromJson((await _api.get('/public/map')).map);

  @override
  Future<PublicSiteDetailModel> publicSite(int id) async =>
      PublicSiteDetailModel.fromJson(
        (await _api.get('/public/projects/$id')).map,
      );

  @override
  Future<List<SitePlaceModel>> searchPlaces(String query) async =>
      SitePlaceModel.listFromJson(
        (await _api.get('/geo/search', query: {'q': query})).map,
      );

  @override
  String webUrl(String path) =>
      path.isEmpty || path.startsWith('http') ? path : '${_api.baseUrl}$path';
}
