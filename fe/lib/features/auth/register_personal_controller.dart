import 'package:buildmap/core/utils/province_order.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/utils/validators.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/auth_recover.dart';
import 'package:buildmap/features/auth/auth_repository.dart';
import 'package:buildmap/features/auth/division_model.dart';
import 'package:flutter/foundation.dart';

/// Tài khoản Cá nhân (màn 4a): họ tên, việc cần làm, khu vực; gửi xong vào app nhà thầu ngay.
class RegisterPersonalController extends ChangeNotifier {
  RegisterPersonalController(this._repository, this._session, this.phone);

  final AuthRepository _repository;
  final SessionController _session;

  /// SĐT đã nhập ở màn đăng nhập.
  final String phone;
  bool _disposed = false;

  bool busy = false;
  String error = '';

  /// Câu báo trung tính của máy chủ (đã tạo tài khoản nhưng chưa cấp phiên).
  String notice = '';
  Map<String, String> fields = const {};

  /// Đã tạo tài khoản và vào phiên đăng nhập.
  bool signedIn = false;

  List<DivisionModel> divisions = const [];
  String province = '';
  final Set<String> _needs = {};

  List<String> get provinceNames =>
      featuredProvincesFirst([for (final d in divisions) d.name]);

  /// Theo thứ tự của [personalNeeds].
  List<String> get needs => [
    for (final n in personalNeeds)
      if (_needs.contains(n)) n,
  ];

  bool isPicked(String need) => _needs.contains(need);

  /// Danh sách tỉnh lỗi thì vẫn gửi được, chỉ không chọn khu vực.
  Future<void> loadDivisions() async {
    if (divisions.isNotEmpty) return;
    try {
      divisions = await _repository.divisions();
    } on ApiException catch (e) {
      error = e.message;
    }
    _notify();
  }

  void setProvince(String value) {
    province = value;
    _notify();
  }

  void toggleNeed(String need) {
    if (!_needs.remove(need)) _needs.add(need);
    _notify();
  }

  /// [later]: bấm "Để sau", tạo tài khoản chưa có tên; Trang chủ nhà thầu nhắc thêm tên sau.
  Future<bool> submit({required String name, bool later = false}) async {
    if (busy) return false;
    error = '';
    notice = '';
    fields = {if (!later) 'name': ?validateRequired(name, 'họ tên')};
    if (fields.isNotEmpty) {
      _notify();
      return false;
    }
    busy = true;
    _notify();
    try {
      final result = await _repository.registerContractor(
        ContractorRegisterInput(
          name: later ? '' : name.trim(),
          phone: phone,
          company: '',
          province: later ? '' : province,
          personal: true,
          needs: later ? const [] : needs,
        ),
      );
      final session = result.session;
      if (session == null) {
        notice = result.message;
      } else {
        await _session.signIn(session.accessToken, phone);
        signedIn = true;
      }
    } on ApiException catch (e) {
      // Máy chủ có thể đã tạo tài khoản (mạng rớt, bấm lại): vào luôn bằng SĐT.
      signedIn =
          shouldRecoverSignIn(e) &&
          await recoverSignIn(_repository, _session, phone, UserRole.nhathau);
      if (!signedIn) error = e.message;
    } on Exception catch (e) {
      error = errorText(e);
    } finally {
      busy = false;
    }
    _notify();
    return signedIn;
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
