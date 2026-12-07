import 'package:buildmap/core/network/api_exception.dart';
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
    OtherSiteModel(lat: 10, lng: 106, recent: true),
    OtherSiteModel(lat: 12, lng: 107, recent: false),
  ],
  dupDays: 30,
);
