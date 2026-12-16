import 'dart:async';

import 'package:buildmap/core/device/capture_location.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/features/contractor/contractor_capture_media.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';
import 'package:buildmap/features/contractor/contractor_capture_pending.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_gallery_backup.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_log_upload.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/shared/ui/app_photo_stamp.dart';
import 'package:flutter/foundation.dart';

/// Chụp nhật ký thi công: in thương hiệu nhà thầu lên ảnh, chọn dự án, tải lên (ảnh trước, rồi từng video).
class ContractorCaptureController extends ChangeNotifier
    with CaptureLocation, NtCaptureMedia, NtCapturePending {
  ContractorCaptureController({
    required this._repository,
    required this._location,
    required this._settings,
    required this._gallery,
    this._projectId,
    this.site,
    this.brandWait = const Duration(seconds: 3),
    this.pendingStore = const NoPendingMediaStore(),
  });

  static const int maxPhotos = NtCaptureMedia.maxPhotos;
  static const int maxVideos = NtCaptureMedia.maxVideos;
  static const int maxVideoBytes = NtCaptureMedia.maxVideoBytes;

  final ContractorRepository _repository;
  final LocationService _location;
  final ContractorSettingsStore _settings;
  final GallerySaver _gallery;
  late final NtGalleryBackup _backup = NtGalleryBackup(_gallery, _settings);
  @override
  late final NtLogUpload logUpload = NtLogUpload(_repository);
  int? _projectId;
  @override
  final PendingMediaStore pendingStore;

  @override
  String get pendingScope => ntPendingScope(projectId, site?.id);

  /// Công trình Vua Thầu ghi nhận: chỉ nhận thành dự án lúc gửi nhật ký đầu tiên.
  final NtSite? site;

  /// Chờ tên / logo in lên ảnh tối đa chừng này rồi mới cho chụp (mạng chậm thì chụp không tên).
  final Duration brandWait;
  Timer? _brandTimer;
  bool _disposed = false;

  /// Dự án của nhật ký; null khi chưa chọn (chụp trước, chọn dự án sau).
  NtProject? project;
  String brand = '';
  Uint8List? logo;
  int logoSize = 2;
  bool badge = true;

  /// Đang tải tên / logo in lên ảnh; khoá nút chụp để ảnh đầu không thiếu thương hiệu.
  bool brandLoading = true;

  /// Lưới căn khung chia ba trên khung ngắm (bật ở Tài khoản).
  bool grid = false;

  bool uploading = false;

  /// Đang tải danh sách dự án để chọn (mạng chậm): nút Tải lên quay, không bấm chồng.
  bool loadingProjects = false;

  /// Ảnh đã lưu vào nhật ký trên máy chủ, còn video chưa gửi: dự án, ghi chú không đổi được nữa.
  bool get started => logUpload.started;
  String error = '';

  /// "Lưu ảnh vào máy" lỗi (lúc chụp hoặc lúc tải lên thử lại); không chặn việc tải lên.
  String saveError = '';

  @override
  int? get projectId => project?.id ?? _projectId;
  bool get hasSite => projectId == null && site != null;
  bool get needsProject => projectId == null && site == null;
  String get targetName => project?.name ?? (hasSite ? site?.name ?? '' : '');
  @override
  DevicePosition? get position => location?.position;

  double get brandScale => ntBrandScale(logoSize);

  AppStampBrand get stampBrand =>
      AppStampBrand(name: brand, logo: logo, scale: brandScale, badge: badge);

  /// Lưới căn khung, hồ sơ nhà thầu (tên in trên ảnh, logo) và dự án đã chọn sẵn; gọi lại sau khi
  /// đóng Tài khoản. Lỗi thì giữ tên, logo đang có (lần đầu: in tên trống).
  Future<void> load() async {
    brandLoading = true;
    _brandTimer?.cancel();
    _brandTimer = Timer(brandWait, _brandDone);
    grid = await _settings.readCameraGrid();
    await _backup.load();
    _notify();
    try {
      final home = await _repository.home();
      final profile = home.profile;
      brand = ntStampBrandName(profile.brand, profile.company, home.userName);
      logoSize = profile.logoSize > 0 ? profile.logoSize : 2;
      badge = profile.showBadge;
      final id = _projectId;
      if (id != null && project == null) {
        for (final p in home.projects) {
          if (p.id == id) project = p;
        }
      }
      _notify();
      final bytes = profile.hasLogo ? await _repository.logoBytes() : null;
      logo = bytes == null || bytes.isEmpty ? null : bytes;
    } on ApiException {
      _notify();
    }
    _brandDone();
  }

  void _brandDone() {
    _brandTimer?.cancel();
    if (!brandLoading) return;
    brandLoading = false;
    _notify();
  }

  @override
  LocationService get locationService => _location;

  @override
  Future<String> geocode(double lat, double lng) =>
      _repository.geocode(lat, lng);

  Future<void> openSettings() => _location.openSettings();

  /// Dự án để chọn cho nhật ký; lỗi thì báo ở [error], trả về null.
  Future<List<NtProject>?> loadProjects() async {
    loadingProjects = true;
    _notify();
    try {
      return await _repository.projects();
    } on ApiException catch (e) {
      error = e.message;
      return null;
    } finally {
      loadingProjects = false;
      _notify();
    }
  }

  void selectProject(NtProject value) {
    project = value;
    _projectId = value.id;
    error = '';
    _notify();
  }

  double? get distance => ntDistance(project, shots, location?.position);

  NtLogMeta get meta => ntLogMeta(shots, location?.position, address);

  /// Tải nhật ký: ảnh trước rồi từng video; lỗi thì giữ phần chưa gửi để bấm Tải lên gửi tiếp.
  Future<NtUploadResult?> upload(String text) async {
    if (uploading) return null;
    saveError = '';
    error = ntUploadProblem(
      hasMedia: hasMedia,
      hasTarget: projectId != null || hasSite,
    );
    if (error.isNotEmpty) {
      _notify();
      return null;
    }
    uploading = true;
    _notify();
    saveError = await saveShots();
    try {
      return await logUpload.send(
        projectId ?? await _claimSite(),
        note: ntComposeNote(categories, text),
        meta: meta,
        photos: [
          for (var k = 0; k < shots.length; k++)
            UploadFile(name: 'nhat-ky-${k + 1}.jpg', bytes: shots[k].bytes),
        ],
        videos: videos,
        onPhotos: () {
          shots = const [];
          _notify();
        },
        onVideo: () {
          videos = videos.skip(1).toList();
          _notify();
        },
      );
    } on ApiException catch (e) {
      error = ntUploadRetryText(e.message, logUpload.started, videos.length);
      return null;
    } finally {
      uploading = false;
      _notify();
    }
  }

  /// Nhận công trình thành dự án (máy chủ trả dự án đã có nếu nhận rồi).
  Future<int> _claimSite() async {
    final claimed = await _repository.claimSite(site?.id ?? 0);
    project = claimed;
    _projectId = claimed.id;
    _notify();
    return claimed.id;
  }

  /// Lưu ngay ảnh vừa chụp vào thư viện ảnh (khi bật); trả câu báo khi chưa lưu được (thử lại lúc tải lên).
  Future<String> saveShots() async {
    final problem = await _backup.save(shots);
    if (_backup.flag(shots) case final flagged?) {
      shots = flagged;
      _notify();
    }
    return problem;
  }

  @override
  void notifyMedia() => _notify();

  @override
  bool get closed => _disposed;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _brandTimer?.cancel();
    super.dispose();
  }
}
