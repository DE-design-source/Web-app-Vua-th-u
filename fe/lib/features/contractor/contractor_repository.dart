import 'dart:typed_data';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/shared/ui/app_photo.dart';

export 'package:buildmap/features/contractor/contractor_api_repository.dart';

abstract interface class ContractorRepository {
  Future<NtHome> home();
  Future<NtSaved<NtProfile>> saveProfile({
    required String company,
    required List<String> specialties,
    required String regions,
    required int years,
  });
  Future<List<NtProject>> projects({NtStatus? status});
  Future<NtSaved<NtProject>> createProject(NtProjectInput input);
  Future<NtProjectDetail> project(int id);
  Future<NtSaved<NtProject>> updateProject(int id, NtProjectInput input);
  Future<String> deleteProject(int id);
  Future<NtUploadResult> addProjectPhotos(
    int projectId,
    List<UploadFile> files,
  );
  Future<NtUploadResult> addLog(
    int projectId, {
    required String note,
    required NtLogMeta meta,
    required List<UploadFile> files,
  });
  Future<String> deleteLog(int projectId, int logId);
  Future<NtLink> logReport(int projectId, int logId);
  Future<NtPublicReport> publicReport(String code);

  /// Dự án của hồ sơ năng lực công khai; [path] là `/nt/<mã>`.
  Future<List<NtPortfolioProject>> publicPortfolio(String path);

  /// Ảnh gốc `/nt/photos/{id}` để lưu về máy.
  Future<Uint8List> photoBytes(int photoId);
  Future<List<NtSite>> sites();
  Future<NtProject> claimSite(int siteId);
  Future<NtLink> portfolio();
  Future<NtSaved<NtProfile>> saveBranding({
    required String brand,
    required int size,
    required bool badge,
  });
  Future<NtSaved<NtProfile>> uploadLogo(UploadFile file);
  Future<NtSaved<NtProfile>> deleteLogo();
  Future<Uint8List> logoBytes();

  /// [public]: khách chưa đăng nhập (`/public/nt/explore`).
  Future<List<NtExploreItem>> explore({
    String query = '',
    String filter = 'all',
    double? lat,
    double? lng,
    bool public = false,
  });
  Future<List<NtDivision>> divisions();
  Future<String> geocode(double lat, double lng);
  Future<NtPlace?> searchPlace(String query);
  Future<void> deleteAccount();

  /// Ảnh nhật ký / dự án `/nt/photos/{id}`, cần [photoHeaders].
  String photoUrl(int photoId, {bool small = true});
  Map<String, String> get photoHeaders;

  /// Ảnh bìa: ảnh của nhà thầu (cần token) hoặc ảnh công khai từ hồ sơ CTV.
  AppPhotoSource? coverSource(int? cover, String coverUrl, {bool small = true});

  /// Đường dẫn tương đối (`/bc/..`, `/nt/..`, `/api/v1/public/..`) -> link đầy đủ.
  String webUrl(String path);

  /// [src] của video (đã có chữ ký).
  Uri videoUri(String src);

  /// Chi tiết công khai của công trình Vua Thầu ghi nhận.
  Future<NtSiteDetail> siteDetail(int siteId);
}
