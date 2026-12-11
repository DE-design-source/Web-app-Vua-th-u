import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_gallery_backup.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/shared/ui/app_brand.dart';
import 'package:buildmap/shared/ui/app_photo_stamp.dart';
import 'package:flutter/foundation.dart';

/// Chụp nhật ký thi công: in thương hiệu nhà thầu lên ảnh, chọn dự án, tải một lần (mô tả + ảnh + video).
class ContractorCaptureController extends ChangeNotifier {
  ContractorCaptureController({
    required this._repository,
    required this._location,
    required this._settings,
    required this._gallery,
    this._projectId,
  });

  static const int maxPhotos = 30;
  static const int maxVideos = 5;
  static const int maxVideoBytes = 200 * 1024 * 1024;

  final ContractorRepository _repository;
  final LocationService _location;
  final ContractorSettingsStore _settings;
  final GallerySaver _gallery;
  late final NtGalleryBackup _backup = NtGalleryBackup(_gallery, _settings);
  int? _projectId;
  bool _disposed = false;

  /// Dự án của nhật ký; null khi chưa chọn (chụp trước, chọn dự án sau).
  NtProject? project;
  String brand = '';
  Uint8List? logo;
  int logoSize = 2;
  bool badge = true;

  /// Lưới căn khung chia ba trên khung ngắm (bật ở Tài khoản).
  bool grid = false;

  LocationResult? location;
  bool locating = false;
  String address = '';

  List<NtShot> shots = const [];
  List<UploadFile> videos = const [];
  Set<String> categories = const {};
  bool uploading = false;
  String error = '';

  /// "Lưu ảnh vào máy" lỗi ở lần tải gần nhất; không chặn việc tải lên.
  String saveError = '';

  int? get projectId => project?.id ?? _projectId;
  bool get full => shots.length >= maxPhotos;
  bool get videosFull => videos.length >= maxVideos;
  bool get hasMedia => shots.isNotEmpty || videos.isNotEmpty;
  bool get hasPosition => location?.position != null;

  double get brandScale => ntBrandScale(logoSize);

  AppStampBrand get stampBrand =>
      AppStampBrand(name: brand, logo: logo, scale: brandScale, badge: badge);

  /// Lưới căn khung, hồ sơ nhà thầu (tên in trên ảnh, logo) và dự án đã chọn sẵn; lỗi thì in tên trống.
  Future<void> load() async {
    grid = await _settings.readCameraGrid();
    await _backup.load();
    _notify();
    try {
      final home = await _repository.home();
      final profile = home.profile;
      brand = [
        profile.brand,
        profile.company,
        home.userName,
      ].map((s) => s.trim()).firstWhere((s) => s.isNotEmpty, orElse: () => '');
      logoSize = profile.logoSize > 0 ? profile.logoSize : 2;
      badge = profile.showBadge;
      final id = _projectId;
      if (id != null && project == null) {
        for (final p in home.projects) {
          if (p.id == id) project = p;
        }
      }
      _notify();
      // Dải chữ trên ảnh luôn in logo Vua Thầu Map; thiếu file mới dùng logo công ty.
      logo = await loadAppMapLogo();
      if (logo == null && profile.hasLogo) {
        final bytes = await _repository.logoBytes();
        logo = bytes.isEmpty ? null : bytes;
      }
      _notify();
    } on ApiException {
      _notify();
    }
  }

  Future<void> locate() async {
    if (locating) return;
    locating = true;
    _notify();
    location = await _location.current();
    locating = false;
    _notify();
    final p = location?.position;
    if (p == null) return;
    try {
      address = await _repository.geocode(p.lat, p.lng);
    } on ApiException {
      address = '';
    }
    _notify();
  }

  Future<void> openSettings() => _location.openSettings();

  /// Dự án để chọn cho nhật ký; lỗi thì báo ở [error], trả về null.
  Future<List<NtProject>?> loadProjects() async {
    try {
      return await _repository.projects();
    } on ApiException catch (e) {
      error = e.message;
      _notify();
      return null;
    }
  }

  /// Thêm ảnh vừa chụp kèm vị trí hiện tại; trả về lý do khi không nhận.
  String addShot(String name, Uint8List bytes, DateTime takenAt) {
    if (full) return 'Mỗi nhật ký tối đa $maxPhotos ảnh.';
    final p = location?.position;
    shots = [
      ...shots,
      NtShot(
        name: name,
        bytes: bytes,
        takenAt: takenAt,
        lat: p?.lat,
        lng: p?.lng,
        address: address,
      ),
    ];
    _notify();
    return '';
  }

  void removeAt(int index) {
    shots = [...shots]..removeAt(index);
    _notify();
  }

  /// Thêm video chờ tải; trả về lý do khi không nhận.
  String addVideo(UploadFile video) {
    if (videosFull) return 'Tối đa $maxVideos video.';
    if (video.bytes.length > maxVideoBytes) return 'Video tối đa 200 MB.';
    videos = [...videos, video];
    _notify();
    return '';
  }

  void removeVideoAt(int index) {
    videos = [...videos]..removeAt(index);
    _notify();
  }

  void toggleCategory(String category) {
    categories = categories.contains(category)
        ? ({...categories}..remove(category))
        : {...categories, category};
    _notify();
  }

  void selectProject(NtProject value) {
    project = value;
    _projectId = value.id;
    error = '';
    _notify();
  }

  double? get distance => ntDistance(project, shots, location?.position);

  NtLogMeta get meta => ntLogMeta(shots, location?.position, address);

  /// Tải nhật ký lên dự án đã chọn; lỗi thì giữ ảnh, video để thử lại.
  Future<NtUploadResult?> upload(String text) async {
    final id = projectId;
    if (uploading) return null;
    saveError = '';
    if (!hasMedia) {
      error = 'Chụp ít nhất 1 ảnh hoặc quay 1 video cho nhật ký hôm nay.';
      _notify();
      return null;
    }
    if (id == null) {
      error = 'Chọn dự án cho nhật ký này rồi bấm Tải lên.';
      _notify();
      return null;
    }
    uploading = true;
    error = '';
    _notify();
    saveError = await _backup.save(shots);
    try {
      final result = await _repository.addLog(
        id,
        note: ntComposeNote(categories, text),
        meta: meta,
        files: [
          for (var k = 0; k < shots.length; k++)
            UploadFile(name: 'nhat-ky-${k + 1}.jpg', bytes: shots[k].bytes),
          ...videos,
        ],
      );
      shots = const [];
      videos = const [];
      return result;
    } on ApiException catch (e) {
      error = '${e.message} Ảnh, video vẫn còn đây, bấm Tải lên để thử lại.';
      return null;
    } finally {
      uploading = false;
      _notify();
    }
  }

  /// Số ảnh, video đang chờ: "3 ảnh + 1 video".
  String get mediaLabel => [
    if (shots.isNotEmpty) '${shots.length} ảnh',
    if (videos.isNotEmpty) '${videos.length} video',
  ].join(' + ');

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
