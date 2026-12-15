import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/utils/company_name.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Kết quả một thao tác: thành công hay không, kèm câu báo để hiện.
typedef NtOutcome = ({bool ok, String message});

/// Trang Tài khoản và Hồ sơ công ty của nhà thầu.
class ContractorAccountController extends ChangeNotifier {
  ContractorAccountController(this._repo, this._settings);

  final ContractorRepository _repo;
  final ContractorSettingsStore _settings;
  bool _disposed = false;

  NtHome? home;
  bool isLoading = false;
  String error = '';
  bool isSaving = false;
  bool isDeleting = false;
  bool isSharing = false;
  bool cameraGrid = false;
  bool saveToDevice = true;

  NtProfile? get profile => home?.profile;

  /// Tên hiện ở đầu trang: tên công ty, chưa có thì tên người dùng.
  String get displayName {
    final company = profile?.company.trim() ?? '';
    return company.isNotEmpty ? company : (home?.userName ?? '');
  }

  Future<void> load() async {
    isLoading = true;
    error = '';
    _notify();
    try {
      home = await _repo.home();
      cameraGrid = await _settings.readCameraGrid();
      saveToDevice = await _settings.readSaveToDevice();
    } on ApiException catch (e) {
      error = e.message;
    }
    isLoading = false;
    _notify();
  }

  Future<NtOutcome> saveProfile({
    required String company,
    required List<String> specialties,
    required String regions,
    required String years,
  }) async {
    if (isSaving) return (ok: false, message: '');
    final n = years.trim().isEmpty ? 0 : int.tryParse(years.trim());
    if (n == null || n < 0) {
      return (ok: false, message: 'Số năm kinh nghiệm là số, ví dụ 10.');
    }
    isSaving = true;
    _notify();
    try {
      final saved = await _repo.saveProfile(
        company: company.trim(),
        specialties: specialties,
        regions: regions.trim(),
        years: n,
      );
      _setProfile(saved.value);
      return (ok: true, message: saved.message);
    } on ApiException catch (e) {
      return (ok: false, message: e.message);
    } finally {
      isSaving = false;
      _notify();
    }
  }

  /// Link hồ sơ năng lực công khai; null khi lỗi (câu báo ở [error]).
  Future<String?> portfolioUrl() async {
    if (isSharing) return null;
    isSharing = true;
    error = '';
    _notify();
    try {
      final link = await _repo.portfolio();
      return _repo.webUrl(link.path);
    } on ApiException catch (e) {
      error = e.message;
      return null;
    } finally {
      isSharing = false;
      _notify();
    }
  }

  /// Lời giới thiệu kèm link, để dán vào Zalo / Messenger.
  String portfolioText(String url) {
    final company = displayCompanyName(home?.displayName);
    return 'Hồ sơ năng lực ${company.isNotEmpty ? company : 'của chúng tôi'}: '
        'các công trình đã và đang thi công, ảnh thực tế có giờ chụp + GPS.\n$url';
  }

  /// false khi máy không lưu được: công tắc trở lại như cũ.
  Future<bool> setCameraGrid(bool on) async {
    cameraGrid = on;
    _notify();
    final ok = await _write(() => _settings.writeCameraGrid(on));
    if (!ok) cameraGrid = !on;
    _notify();
    return ok;
  }

  /// false khi máy không lưu được: công tắc trở lại như cũ.
  Future<bool> setSaveToDevice(bool on) async {
    saveToDevice = on;
    _notify();
    final ok = await _write(() => _settings.writeSaveToDevice(on));
    if (!ok) saveToDevice = !on;
    _notify();
    return ok;
  }

  static Future<bool> _write(Future<void> Function() write) async {
    try {
      await write();
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> deleteAccount() async {
    if (isDeleting) return false;
    isDeleting = true;
    error = '';
    _notify();
    try {
      await _repo.deleteAccount();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      return false;
    } finally {
      isDeleting = false;
      _notify();
    }
  }

  void _setProfile(NtProfile value) {
    final h = home;
    if (h == null) return;
    home = NtHome(
      userName: h.userName,
      phone: h.phone,
      profile: value,
      projects: h.projects,
      sites: h.sites,
      stats: h.stats,
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
