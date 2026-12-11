import 'dart:typed_data';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/shared/ui/app_photo.dart';

import 'contractor_json.dart';

/// Bản giả: ghi lại lời gọi vào [calls]; [nextError] ném ra ở lời gọi kế tiếp.
class FakeContractorRepository implements ContractorRepository {
  final List<String> calls = [];
  ApiException? nextError;

  /// Khi khác null, mọi lời gọi chờ future này xong (giữ trạng thái đang tải / đang gửi).
  Future<void>? gate;

  NtHome homeData = NtHome.fromJson(ntHomeJson());
  List<NtProject> projectsData = [NtProject.fromJson(ntProjectJson())];
  NtProjectDetail detailData = NtProjectDetail.fromJson(ntDetailJson());
  List<NtSite> sitesData = [NtSite.fromJson(ntSiteJson())];
  List<NtExploreItem> exploreData = [NtExploreItem.fromJson(ntExploreJson())];
  List<NtDivision> divisionsData = [
    for (final d in ntDivisionsJson) NtDivision.fromJson(d),
  ];
  NtUploadResult uploadData = NtUploadResult.fromJson(ntUploadJson());
  NtPublicReport reportData = NtPublicReport.fromJson(ntPublicReportJson());
  NtPlace? placeData = const NtPlace(name: 'Hải Châu', lat: 16.06, lng: 108.22);
  Uint8List logoData = Uint8List(0);
  String address = '12 Lê Lợi, Hải Châu, Đà Nẵng';

  /// Câu báo máy chủ trả khi lưu logo trên ảnh (rỗng: máy chủ không gửi).
  String brandingMessage = 'Đã lưu logo trên ảnh.';

  /// Dữ liệu dự án / nhật ký đã gửi, theo thứ tự.
  final List<NtProjectInput> projectInputs = [];
  final List<NtLogMeta> logMetas = [];
  final List<String> logNotes = [];
  final List<List<UploadFile>> uploads = [];

  Future<void> _call(String name) async {
    calls.add(name);
    final e = nextError;
    nextError = null;
    if (e != null) throw e;
    await gate;
  }

  NtProfile get _profile => homeData.profile;

  @override
  Future<NtHome> home() async {
    await _call('home');
    return homeData;
  }

  @override
  Future<NtSaved<NtProfile>> saveProfile({
    required String company,
    required List<String> specialties,
    required String regions,
    required int years,
  }) async {
    await _call('saveProfile $company');
    return NtSaved(_profile, 'Đã lưu hồ sơ công ty.');
  }

  @override
  Future<List<NtProject>> projects({NtStatus? status}) async {
    await _call('projects ${status?.apiValue ?? ''}'.trim());
    return [
      for (final p in projectsData)
        if (status == null || p.status == status) p,
    ];
  }

  @override
  Future<NtSaved<NtProject>> createProject(NtProjectInput input) async {
    await _call('createProject ${input.name}');
    projectInputs.add(input);
    return NtSaved(detailData.project, 'Đã tạo dự án ${input.name}.');
  }

  @override
  Future<NtProjectDetail> project(int id) async {
    await _call('project $id');
    return detailData;
  }

  @override
  Future<NtSaved<NtProject>> updateProject(int id, NtProjectInput input) async {
    await _call('updateProject $id ${input.status.apiValue}');
    projectInputs.add(input);
    return NtSaved(detailData.project, 'Đã lưu dự án.');
  }

  @override
  Future<String> deleteProject(int id) async {
    await _call('deleteProject $id');
    return 'Đã xoá dự án ${detailData.project.name}.';
  }

  @override
  Future<NtUploadResult> addProjectPhotos(
    int projectId,
    List<UploadFile> files,
  ) async {
    await _call('addProjectPhotos $projectId ${files.length}');
    uploads.add(files);
    return uploadData;
  }

  @override
  Future<NtUploadResult> addLog(
    int projectId, {
    required String note,
    required NtLogMeta meta,
    required List<UploadFile> files,
  }) async {
    await _call('addLog $projectId ${files.length}');
    logNotes.add(note);
    logMetas.add(meta);
    uploads.add(files);
    return uploadData;
  }

  @override
  Future<String> deleteLog(int projectId, int logId) async {
    await _call('deleteLog $projectId $logId');
    return 'Đã xoá nhật ký.';
  }

  @override
  Future<NtLink> logReport(int projectId, int logId) async {
    await _call('logReport $projectId $logId');
    return const NtLink(code: '70-abc', path: '/bc/70-abc');
  }

  @override
  Future<NtPublicReport> publicReport(String code) async {
    await _call('publicReport $code');
    return reportData;
  }

  @override
  Future<List<NtSite>> sites() async {
    await _call('sites');
    return sitesData;
  }

  @override
  Future<NtProject> claimSite(int siteId) async {
    await _call('claimSite $siteId');
    return detailData.project;
  }

  @override
  Future<NtLink> portfolio() async {
    await _call('portfolio');
    return const NtLink(code: '9-abc', path: '/nt/9-abc');
  }

  @override
  Future<NtSaved<NtProfile>> saveBranding({
    required String brand,
    required int size,
    required bool badge,
  }) async {
    await _call('saveBranding $brand $size $badge');
    return NtSaved(_profile, brandingMessage);
  }

  @override
  Future<NtSaved<NtProfile>> uploadLogo(UploadFile file) async {
    await _call('uploadLogo ${file.name}');
    return NtSaved(
      NtProfile.fromJson(ntProfileJson(hasLogo: true)),
      'Đã tải logo lên.',
    );
  }

  @override
  Future<NtSaved<NtProfile>> deleteLogo() async {
    await _call('deleteLogo');
    return NtSaved(NtProfile.fromJson(ntProfileJson()), 'Đã bỏ logo.');
  }

  @override
  Future<Uint8List> logoBytes() async {
    await _call('logoBytes');
    return logoData;
  }

  @override
  Future<List<NtExploreItem>> explore({
    String query = '',
    String filter = 'all',
    double? lat,
    double? lng,
    bool public = false,
  }) async {
    await _call('explore${public ? ' public' : ''} $filter $query'.trim());
    return exploreData;
  }

  @override
  Future<List<NtDivision>> divisions() async {
    await _call('divisions');
    return divisionsData;
  }

  @override
  Future<String> geocode(double lat, double lng) async {
    await _call('geocode');
    return address;
  }

  @override
  Future<NtPlace?> searchPlace(String query) async {
    await _call('searchPlace $query');
    return placeData;
  }

  @override
  Future<void> deleteAccount() => _call('deleteAccount');

  @override
  String photoUrl(int photoId, {bool small = true}) =>
      'http://test/nt/photos/$photoId${small ? '?size=small' : ''}';

  @override
  Map<String, String> get photoHeaders => const {};

  @override
  AppPhotoSource? coverSource(
    int? cover,
    String coverUrl, {
    bool small = true,
  }) {
    if (cover != null && cover > 0) {
      return AppPhotoSource(photoUrl(cover, small: small), const {});
    }
    return coverUrl.isEmpty ? null : AppPhotoSource(webUrl(coverUrl), const {});
  }

  @override
  String webUrl(String path) => 'http://test$path';

  @override
  Uri videoUri(String src) => Uri.parse(webUrl(src));

  List<NtPortfolioProject> portfolioData = const [
    NtPortfolioProject(name: 'Dự án khác', report: '/bc/1-old'),
    NtPortfolioProject(name: 'Nhà phố anh Hưng', report: '/bc/70-abc'),
  ];
  Uint8List photoData = Uint8List.fromList([1, 2, 3]);

  @override
  Future<List<NtPortfolioProject>> publicPortfolio(String path) async {
    await _call('publicPortfolio $path');
    return portfolioData;
  }

  @override
  Future<Uint8List> photoBytes(int photoId) async {
    await _call('photoBytes $photoId');
    return photoData;
  }

  NtSiteDetail siteDetailData = NtSiteDetail.fromJson(ntSiteDetailJson());

  @override
  Future<NtSiteDetail> siteDetail(int siteId) async {
    await _call('siteDetail $siteId');
    return siteDetailData;
  }
}
