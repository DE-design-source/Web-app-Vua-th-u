import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/storage/session_store.dart';
import 'package:flutter/foundation.dart';

enum SessionStatus { starting, failed, signedOut, signedIn }

/// Phiên đăng nhập của toàn app: token, người dùng, cấu hình.
class SessionController extends ChangeNotifier {
  SessionController({
    required this._api,
    required this._repository,
    required this._store,
  }) {
    _api.onUnauthorized = () => signOut(expired: true);
  }

  /// Câu báo sau khi xoá tài khoản, dùng khi máy chủ không gửi kèm câu báo.
  static const String deletedNotice =
      'Đã xoá tài khoản và thông tin cá nhân của bạn.';

  final ApiClient _api;
  final SessionRepository _repository;
  final SessionStore _store;

  SessionStatus status = SessionStatus.starting;
  String error = '';
  String notice = '';
  String lastPhone = '';

  /// Vai trò đã đăng nhập lần trước, để màn đăng nhập chọn sẵn; null khi chưa có.
  UserRole? lastRole;
  MeModel? me;
  AppConfigModel? config;

  /// Vai trò của người đang đăng nhập; null khi chưa đăng nhập.
  UserRole? get role => me?.user.role;

  /// Chưa đăng nhập: vẫn dùng app ở chế độ khách.
  bool get isGuest => status == SessionStatus.signedOut;

  Future<void> start() async {
    status = SessionStatus.starting;
    notifyListeners();
    try {
      lastPhone = await _store.readLastPhone();
      lastRole = _known(await _store.readRole());
      _api.token = await _store.readToken();
      // Cấu hình và người dùng gọi song song (Future.wait ném nguyên lỗi đầu tiên, giữ xử lý 401/403).
      final config = _repository.config();
      final me = _api.token == null ? null : _repository.me();
      await Future.wait<Object?>([config, ?me]);
      this.config = await config;
      if (me != null) this.me = await me;
      status = me == null ? SessionStatus.signedOut : SessionStatus.signedIn;
    } on ApiException catch (e) {
      if (e.isUnauthorized) return;
      // Tài khoản bị khoá / đang xác minh lại: bỏ phiên, vào chế độ khách và báo lý do,
      // không kẹt ở màn "Thử lại" (thử lại vẫn 403).
      if (e.status == 403 && _api.token != null) {
        return signOut(notice: e.message);
      }
      error = e.message;
      status = SessionStatus.failed;
    } on Exception {
      error = 'Không mở được phiên đăng nhập trên máy này, thử lại nhé.';
      status = SessionStatus.failed;
    }
    notifyListeners();
  }

  Future<void> signIn(String token, String phone) async {
    _api.token = token;
    try {
      me = await _repository.me();
    } on ApiException {
      _api.token = null;
      rethrow;
    }
    try {
      await _store.writeToken(token);
    } on Exception {
      // Không lưu được token (kho bảo mật lỗi): chưa vào phiên, để nơi gọi báo lỗi.
      _api.token = null;
      me = null;
      rethrow;
    }
    await _store.writeLastPhone(phone);
    lastPhone = phone;
    final signedRole = me?.user.role;
    if (signedRole != null && signedRole != UserRole.other) {
      await _store.writeRole(signedRole.api);
      lastRole = signedRole;
    }
    notice = '';
    status = SessionStatus.signedIn;
    notifyListeners();
  }

  /// Chuyển giữa CTV và nhà thầu trên cùng SĐT, không đăng xuất; trả câu báo để hiện.
  Future<String> switchRole(UserRole target) async {
    final result = await _repository.switchRole(target);
    final old = _api.token;
    _api.token = result.token;
    try {
      me = await _repository.me();
      await _store.writeToken(result.token);
    } on Exception {
      _api.token = old;
      rethrow;
    }
    final role = me?.user.role;
    if (role != null && role != UserRole.other) {
      await _store.writeRole(role.api);
      lastRole = role;
    }
    notifyListeners();
    if (result.message.isNotEmpty) return result.message;
    return 'Đã chuyển sang tài khoản ${role == UserRole.nhathau ? 'Doanh nghiệp' : 'Cộng tác viên'}.';
  }

  Future<void> refresh() async {
    me = await _repository.me();
    notifyListeners();
  }

  void updateMe(MeModel value) {
    me = value;
    notifyListeners();
  }

  /// [notice]: câu báo hiện khi về chế độ khách; [expired] dùng câu hết phiên;
  /// [forget] (đã xoá tài khoản): quên SĐT và vai trò lần trước để không điền sẵn.
  Future<void> signOut({
    bool expired = false,
    String notice = '',
    bool forget = false,
  }) async {
    _api.token = null;
    me = null;
    this.notice = expired
        ? 'Phiên đăng nhập đã hết hạn, đăng nhập lại nhé.'
        : notice;
    if (forget) {
      lastPhone = '';
      lastRole = null;
    }
    status = SessionStatus.signedOut;
    notifyListeners();
    await _store.writeToken(null);
    if (forget) {
      await _store.writeLastPhone('');
      await _store.writeRole('');
    }
  }

  static UserRole? _known(String value) => switch (UserRole.fromApi(value)) {
    UserRole.other => null,
    final role => role,
  };
}
