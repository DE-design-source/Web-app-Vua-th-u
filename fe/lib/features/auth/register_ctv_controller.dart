import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/auth_repository.dart';
import 'package:buildmap/features/auth/division_model.dart';
import 'package:flutter/foundation.dart';

/// Lựa chọn trên màn đăng ký Cộng tác viên: Cá nhân / Tổ đội, hạng mục, tỉnh, phường.
/// Gửi đăng ký vẫn qua `AuthController.register`.
class RegisterCtvController extends ChangeNotifier {
  RegisterCtvController(this._repository);

  final AuthRepository _repository;
  bool _disposed = false;

  /// Tham gia dạng tổ đội (vai trò `todoi`).
  bool team = false;

  List<DivisionModel> divisions = const [];
  bool loadingDivisions = false;
  String divisionError = '';
  String province = '';
  String ward = '';
  final Set<String> _categories = {};

  List<String> get provinceNames => [for (final d in divisions) d.name];

  List<String> get wardNames => [
    for (final d in divisions)
      if (d.name == province) ...d.wards,
  ];

  /// Theo thứ tự của [contractorCategories].
  List<String> get categories => [
    for (final c in contractorCategories)
      if (_categories.contains(c)) c,
  ];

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

  void setTeam(bool value) {
    team = value;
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

  void toggleCategory(String category) {
    if (!_categories.remove(category)) _categories.add(category);
    _notify();
  }

  /// Thông tin gửi `POST /auth/register` giống app cũ.
  RegisterInput input({
    required String name,
    required String phone,
    required String company,
    required String street,
  }) => RegisterInput(
    name: name.trim(),
    phone: phone.trim(),
    province: province,
    ward: ward,
    street: street.trim(),
    team: team,
    company: team ? company.trim() : '',
    categories: team ? categories : const [],
  );

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
