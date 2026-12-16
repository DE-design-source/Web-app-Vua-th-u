import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/utils/validators.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/auth_recover.dart';
import 'package:buildmap/features/auth/auth_repository.dart';
import 'package:flutter/foundation.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._repository, this._session, {this.role});

  final AuthRepository _repository;
  final SessionController _session;
  bool _disposed = false;

  /// Vai trò đang chọn ở màn đăng nhập; null khi chưa chọn.
  UserRole? role;
  bool busy = false;
  String error = '';
  Map<String, String> fields = const {};

  /// Câu báo nổi cho lần gửi vừa rồi: lỗi máy chủ, hoặc nhắc xem ô báo đỏ; rỗng khi không lỗi.
  String get failure => error.isNotEmpty
      ? error
      : fields.isEmpty
      ? ''
      : 'Kiểm tra lại các ô báo đỏ.';

  /// Máy chủ báo chọn nhầm vai trò: gợi ý chuyển sang vai trò này.
  UserRole? switchTo;

  /// SĐT chưa có tài khoản nhà thầu (hoặc đang chờ xác minh).
  PhoneNotRegistered? contractorNote;

  /// Người dùng tự bấm chọn Cộng tác viên (thẩm định viên muốn vào như CTV).
  bool pickedCtv = false;

  void pickRole(UserRole value) {
    if (busy) return;
    role = value;
    pickedCtv = value == UserRole.ctv;
    _clear();
    _notify();
  }

  /// Sửa SĐT: bỏ các câu báo của lần gửi trước.
  void clearNotes() {
    if (error.isEmpty &&
        fields.isEmpty &&
        switchTo == null &&
        contractorNote == null) {
      return;
    }
    _clear();
    _notify();
  }

  /// Chỉ nhập SĐT: thử vai trò [role] (mặc định CTV); máy chủ báo SĐT thuộc vai trò khác thì tự thử lại vai trò đó.
  Future<PhoneOutcome> submitPhone(String raw, [UserRole? as]) async {
    if (busy) return const PhoneFailed();
    final first = as ?? role ?? UserRole.ctv;
    _clear();
    final invalid = validatePhone(raw);
    if (invalid != null) {
      fields = {'phone': invalid};
      _notify();
      return const PhoneFailed();
    }
    busy = true;
    _notify();
    try {
      var outcome = await _tryPhone(normalizePhone(raw), first);
      if (outcome case PhoneWrongRole(:final suggested)) {
        _clear();
        outcome = await _tryPhone(normalizePhone(raw), suggested);
      }
      return outcome;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<PhoneOutcome> _tryPhone(String phone, UserRole as) async {
    role = as;
    try {
      final result = await _repository.phone(phone, as: as);
      final session = result.session;
      if (session != null) {
        await _session.signIn(session.accessToken, result.phone, as: as);
        return const PhoneSignedIn();
      }
      // Thẩm định viên do admin bật cờ cho CTV: không tự đăng ký ở app.
      if (as == UserRole.appraiser) {
        error = appraiserNotRegistered;
        return const PhoneFailed();
      }
      final note = PhoneNotRegistered(
        result.phone,
        ntPending: result.ntPending,
      );
      if (result.ntPending) contractorNote = note;
      return note;
    } on ApiException catch (e) {
      // Nhà thầu đang được xác minh lại (403): hiện ghi chú chờ, không báo lỗi đỏ.
      if (e.status == 403 && e.message.contains('xác minh')) {
        final note = PhoneNotRegistered(phone, ntPending: true);
        contractorNote = note;
        return note;
      }
      _fail(e);
      final suggested = _suggested(e, as);
      if (suggested == null) return const PhoneFailed();
      switchTo = suggested;
      return PhoneWrongRole(suggested);
    } on Exception {
      // Kho bảo mật trên máy lỗi khi lưu phiên (PlatformException...).
      error = 'Không lưu được phiên đăng nhập trên máy này, thử lại nhé.';
      return const PhoneFailed();
    }
  }

  static const String appraiserNotRegistered =
      'Số này chưa có tài khoản thẩm định. Liên hệ admin Vua Thầu.';

  /// Máy chủ (409): 'Số ... là tài khoản Nhà thầu. Chọn "Nhà thầu" để đăng nhập.'
  /// Chọn ô Thẩm định thì không tự đổi sang vai trò khác: chỉ hiện câu báo của máy chủ.
  static UserRole? _suggested(ApiException e, UserRole picked) {
    if (e.status != 409 || picked == UserRole.appraiser) return null;
    final role = e.message.contains('"Nhà thầu"')
        ? UserRole.nhathau
        : e.message.contains('"Cộng tác viên"')
        ? UserRole.ctv
        : null;
    return role == picked ? null : role;
  }

  Future<bool> register(RegisterInput input) async {
    final invalid = <String, String>{
      'name': ?validateRequired(input.name, 'họ tên'),
      'phone': ?validatePhone(input.phone),
    };
    final hasBank = '${input.bankName}${input.bankNumber}${input.bankOwner}'
        .trim()
        .isNotEmpty;
    if (hasBank) {
      invalid.addAll({
        'bankName': ?validateRequired(input.bankName, 'ngân hàng'),
        'bankNumber': ?validateBankNumber(input.bankNumber),
        'bankOwner': ?validateRequired(input.bankOwner, 'tên chủ tài khoản'),
      });
    }
    if (invalid.isNotEmpty) {
      _clear();
      fields = invalid;
      _notify();
      return false;
    }
    var done = false;
    final phone = normalizePhone(input.phone);
    await _run(() async {
      try {
        final session = await _repository.register(input);
        await _session.signIn(session.accessToken, phone);
      } on ApiException catch (e) {
        // Máy chủ có thể đã tạo tài khoản (mạng rớt, bấm lại): vào luôn bằng SĐT.
        if (!shouldRecoverSignIn(e) ||
            !await recoverSignIn(_repository, _session, phone, UserRole.ctv)) {
          rethrow;
        }
      }
      done = true;
    });
    return done;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    _clear();
    busy = true;
    _notify();
    try {
      await action();
    } on ApiException catch (e) {
      _fail(e);
    } on Exception catch (e) {
      error = errorText(e);
    }
    busy = false;
    _notify();
  }

  void _fail(ApiException e) {
    error = e.fields.isEmpty ? e.message : '';
    fields = e.fields;
  }

  void _clear() {
    error = '';
    fields = const {};
    switchTo = null;
    contractorNote = null;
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
