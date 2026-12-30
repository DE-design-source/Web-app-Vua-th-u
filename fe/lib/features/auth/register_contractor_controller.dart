import 'package:buildmap/core/utils/province_order.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/utils/validators.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/auth_recover.dart';
import 'package:buildmap/features/auth/auth_repository.dart';
import 'package:buildmap/features/auth/division_model.dart';
import 'package:flutter/foundation.dart';

/// Nhà thầu tự đăng ký trong app: gửi xong là vào app ngay, không chờ xác minh.
class RegisterContractorController extends ChangeNotifier {
  RegisterContractorController(
    this._repository,
    this._session, {
    this._uploadLogo,
  });

  final AuthRepository _repository;
  final SessionController _session;

  /// Tải logo lên sau khi đã vào phiên (máy chủ cần đăng nhập mới nhận logo).
  final Future<void> Function(UploadFile file)? _uploadLogo;
  bool _disposed = false;

  /// Logo đã chọn, tải lên khi bấm Hoàn tất; null là dùng tên công ty dạng chữ.
  UploadFile? logo;

  /// Tài khoản đã tạo nhưng tải logo lỗi; rỗng khi không lỗi.
  String logoError = '';

  bool busy = false;
  String error = '';
  Map<String, String> fields = const {};

  /// Đã tạo tài khoản và vào phiên đăng nhập.
  bool signedIn = false;

  /// Máy chủ cũ chưa cấp phiên: câu báo khi gửi xong; rỗng khi chưa gửi.
  String sent = '';

  List<DivisionModel> divisions = const [];
  bool loadingDivisions = false;
  String divisionError = '';
  String province = '';
  String ward = '';
  final Set<String> _categories = {};

  List<String> get provinceNames =>
      featuredProvincesFirst([for (final d in divisions) d.name]);

  List<String> get wardNames => [
    for (final d in divisions)
      if (d.name == province) ...d.wards,
  ];

  /// Theo thứ tự của [contractorCategories].
  List<String> get categories => [
    for (final c in contractorCategories)
      if (_categories.contains(c)) c,
  ];

  /// Đã chọn gì ngoài ô nhập chữ (tỉnh, hạng mục, logo): thoát phải hỏi lại.
  bool get hasPicks =>
      province.isNotEmpty || _categories.isNotEmpty || logo != null;

  bool isPicked(String category) => _categories.contains(category);

  Future<void> loadDivisions() async {
    if (loadingDivisions || divisions.isNotEmpty) return;
    loadingDivisions = true;
    divisionError = '';
    _notify();
    try {
      divisions = await _repository.divisions();
    } on ApiException catch (e) {
      divisionError = e.message;
    }
    loadingDivisions = false;
    _notify();
  }

  void setProvince(String value) {
    if (value == province) return;
    province = value;
    ward = '';
    _notify();
  }

  void setWard(String value) {
    ward = value;
    _notify();
  }

  void setLogo(UploadFile file) {
    logo = file;
    _notify();
  }

  void clearLogo() {
    logo = null;
    _notify();
  }

  void toggleCategory(String category) {
    if (!_categories.remove(category)) {
      if (_categories.length >= maxContractorCategories) return;
      _categories.add(category);
    }
    _notify();
  }

  Future<bool> submit({
    required String name,
    required String phone,
    required String company,
    required String street,
  }) async {
    if (busy) return false;
    error = '';
    fields = {
      'name': ?validateRequired(name, 'họ tên'),
      'phone': ?validatePhone(phone),
      'company': ?validateRequired(company, 'tên công ty'),
    };
    if (fields.isNotEmpty) {
      _notify();
      return false;
    }
    busy = true;
    _notify();
    final normalized = normalizePhone(phone);
    try {
      final result = await _repository.registerContractor(
        ContractorRegisterInput(
          name: name.trim(),
          phone: normalized,
          company: company.trim(),
          categories: categories,
          province: province,
          ward: ward,
          street: street.trim(),
        ),
      );
      final session = result.session;
      if (session == null) {
        sent = result.message;
      } else {
        await _session.signIn(session.accessToken, normalized);
        signedIn = true;
        await _sendLogo();
      }
    } on ApiException catch (e) {
      // Máy chủ có thể đã tạo tài khoản (mạng rớt, bấm lại): vào luôn bằng SĐT.
      if (shouldRecoverSignIn(e) &&
          await recoverSignIn(
            _repository,
            _session,
            normalized,
            UserRole.nhathau,
          )) {
        signedIn = true;
        await _sendLogo();
      } else {
        error = e.fields.isEmpty ? e.message : '';
        fields = e.fields;
      }
    } on Exception catch (e) {
      // Kho bảo mật trên máy lỗi khi lưu phiên (PlatformException...).
      error = errorText(e);
    } finally {
      busy = false;
    }
    _notify();
    return signedIn || sent.isNotEmpty;
  }

  /// Lỗi tải logo không làm hỏng đăng ký: báo để thêm lại ở Cài đặt > Logo trên ảnh.
  Future<void> _sendLogo() async {
    final file = logo;
    final upload = _uploadLogo;
    if (file == null || upload == null) return;
    try {
      await upload(file);
    } on ApiException catch (e) {
      logoError = e.message;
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
}
