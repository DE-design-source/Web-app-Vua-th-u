import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/site/public_site_model.dart';
import 'package:buildmap/features/site/site_model.dart';
import 'package:buildmap/features/site/site_repository.dart';

class FakeSiteRepository implements SiteRepository {
  FakeSiteRepository(this.result, {this.failures = 0, SiteMapModel? public})
    : public = public ?? publicSampleSites;

  final SiteMapModel result;
  final SiteMapModel public;

  /// Số lần đầu trả lỗi trước khi trả [result].
  int failures;
  int calls = 0;
  int publicCalls = 0;
  final List<int> detailCalls = [];

  @override
  Future<SiteMapModel> sites() async {
    calls++;
    _maybeFail();
    return result;
  }

  @override
  Future<SiteMapModel> publicSites() async {
    publicCalls++;
    _maybeFail();
    return public;
  }

  @override
  Future<PublicSiteDetailModel> publicSite(int id) async {
    detailCalls.add(id);
    _maybeFail();
    return publicSampleDetail(id);
  }

  @override
  String webUrl(String path) => path.isEmpty ? '' : 'http://test$path';

  void _maybeFail() {
    if (failures > 0) {
      failures--;
      throw const ApiException('Mất mạng', code: 'network');
    }
  }
}

MySiteModel mySite(int id, String address) => MySiteModel(
  id: id,
  lat: 16,
  lng: 108,
  status: 'draft',
  address: address,
  lastAt: DateTime.utc(2026, 12),
  recent: true,
);

final SiteMapModel sampleSites = SiteMapModel(
  mine: [mySite(1, '12 Lê Lợi, Đà Nẵng'), mySite(2, '5 Nguyễn Huệ, Huế')],
  others: const [
    OtherSiteModel(lat: 10, lng: 106, recent: true),
    OtherSiteModel(lat: 11, lng: 106, recent: true),
    OtherSiteModel(lat: 12, lng: 107, recent: false),
  ],
  dupDays: 30,
);

const SiteMapModel publicSampleSites = SiteMapModel(
  mine: [],
  others: [
    OtherSiteModel(id: 41, lat: 10, lng: 106, recent: true),
    OtherSiteModel(id: 42, lat: 12, lng: 107, recent: false),
  ],
  dupDays: 30,
);

PublicSiteDetailModel publicSampleDetail(int id) => PublicSiteDetailModel(
  id: id,
  address: '44E Võ Thị Sáu, P. Tân Định, TP. Hồ Chí Minh',
  provinceName: 'TP. Hồ Chí Minh',
  stage: 'Xây phần thô',
  contractor: 'Thiết Thạch',
  photos: const [
    PublicPhotoModel(path: '/api/v1/public/photos/1?s=a', time: ''),
    PublicPhotoModel(path: '/api/v1/public/photos/2?s=b', time: ''),
  ],
  floors: 3,
  takenAt: DateTime.utc(2026, 12, 8, 3),
  lat: 10.78,
  lng: 106.69,
);
