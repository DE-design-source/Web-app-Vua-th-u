import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/utils/validators.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/auth_repository.dart';
import 'package:buildmap/features/auth/division_model.dart';
import 'package:flutter/foundation.dart';

/// Nhà thầu tự đăng ký trong app; Vua Thầu xác minh xong mới có tài khoản.
class RegisterContractorController extends ChangeNotifier {
  RegisterContractorController(this._repository);

  final AuthRepository _repository;
  bool _disposed = false;

  bool busy = false;
  String error = '';
  Map<String, String> fields = const {};

  /// Câu báo của máy chủ khi gửi xong; rỗng khi chưa gửi.
  String sent = '';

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

  /// Đã chọn gì ngoài ô nhập chữ (tỉnh, hạng mục): thoát phải hỏi lại.
  bool get hasPicks => province.isNotEmpty || _categories.isNotEmpty;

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
    try {
      sent = await _repository.registerContractor(
        ContractorRegisterInput(
          name: name.trim(),
          phone: normalizePhone(phone),
          company: company.trim(),
          categories: categories,
          province: province,
          ward: ward,
          street: street.trim(),
        ),
      );
    } on ApiException catch (e) {
      error = e.fields.isEmpty ? e.message : '';
      fields = e.fields;
    }
    busy = false;
    _notify();
    return sent.isNotEmpty;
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
