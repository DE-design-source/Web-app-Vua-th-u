import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_account_controller.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter/foundation.dart';

/// Nhãn cỡ logo: 1 Nhỏ, 2 Vừa, 3 Lớn.
const List<(int, String)> ntLogoSizes = [(1, 'Nhỏ'), (2, 'Vừa'), (3, 'Lớn')];

/// Độ dài tối đa của tên thương hiệu in trên ảnh.
const int ntBrandMaxLength = 20;

/// Trang "Logo trên ảnh": logo / tên thương hiệu, cỡ, nhãn xác minh.
class ContractorLogoController extends ChangeNotifier {
  ContractorLogoController(this._repo);

  final ContractorRepository _repo;
  bool _disposed = false;

  NtProfile? profile;
  String company = '';
  Uint8List? logo;
  bool isLoading = false;
  String error = '';
  bool isUploading = false;
  bool isSaving = false;
  int size = 2;
  bool badge = true;

  bool get hasLogo => profile?.hasLogo ?? false;

  String get sizeLabel =>
      ntLogoSizes.firstWhere((s) => s.$1 == size, orElse: () => (2, 'Vừa')).$2;

  Future<void> load() async {
    isLoading = true;
    error = '';
    _notify();
    try {
      final home = await _repo.home();
      final p = home.profile;
      profile = p;
      company = p.company.trim();
      size = p.logoSize.clamp(1, 3);
      badge = p.showBadge;
      logo = p.hasLogo ? await _logoBytes() : null;
    } on ApiException catch (e) {
      error = e.message;
    }
    isLoading = false;
    _notify();
  }

  Future<Uint8List?> _logoBytes() async {
    try {
      final bytes = await _repo.logoBytes();
      return bytes.isEmpty ? null : bytes;
    } on ApiException {
      return null;
    }
  }

  void setSize(int value) {
    size = value.clamp(1, 3);
    _notify();
  }

  void setBadge(bool value) {
    badge = value;
    _notify();
  }

  Future<NtOutcome> uploadLogo(UploadFile file) =>
      _upload(() => _repo.uploadLogo(file), file.bytes, 'Đã tải logo lên.');

  Future<NtOutcome> deleteLogo() => _upload(_repo.deleteLogo, null, '');

  Future<NtOutcome> _upload(
    Future<NtSaved<NtProfile>> Function() action,
    Uint8List? bytes,
    String done,
  ) async {
    if (isUploading) return (ok: false, message: '');
    isUploading = true;
    _notify();
    try {
      final saved = await action();
      profile = saved.value;
      logo = saved.value.hasLogo ? bytes : null;
      return (ok: true, message: _or(saved.message, done));
    } on ApiException catch (e) {
      return (ok: false, message: e.message);
    } finally {
      isUploading = false;
      _notify();
    }
  }

  Future<NtOutcome> save(String brand) async {
    if (isSaving) return (ok: false, message: '');
    isSaving = true;
    _notify();
    try {
      final saved = await _repo.saveBranding(
        brand: brand.trim(),
        size: size,
        badge: badge,
      );
      profile = saved.value;
      return (ok: true, message: _or(saved.message, 'Đã lưu.'));
    } on ApiException catch (e) {
      return (ok: false, message: e.message);
    } finally {
      isSaving = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  static String _or(String message, String fallback) =>
      message.isNotEmpty ? message : fallback;
}
