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
    this.onLeave,
  }) {
    _api.onUnauthorized = () => signOut(expired: true);
  }

  /// Câu báo sau khi xoá tài khoản, dùng khi máy chủ không gửi kèm câu báo.
  static const String deletedNotice =
      'Đã xoá tài khoản và thông tin cá nhân của bạn.';

  static const String expiredNotice =
      'Phiên đăng nhập đã hết hạn, đăng nhập lại nhé.';

  static const String offlineNotice =
      'Đang ngoại tuyến: vẫn chụp được, ảnh chờ tải lên khi có mạng.';

  final ApiClient _api;
  final SessionRepository _repository;
  final SessionStore _store;

  /// Tự đăng xuất hoặc xoá tài khoản (không phải hết phiên): dọn dữ liệu trên máy của [userId].
  final Future<void> Function(int userId)? onLeave;

  SessionStatus status = SessionStatus.starting;
  String error = '';
  String notice = '';
  String lastPhone = '';

  /// Vai trò đã đăng nhập lần trước, để màn đăng nhập chọn sẵn; null khi chưa có.
  UserRole? lastRole;
  MeModel? me;
  AppConfigModel? config;

  /// Mở app khi mất mạng: đang dùng cấu hình, người dùng nhớ trên máy.
  bool offline = false;

  /// Vai trò của người đang đăng nhập; null khi chưa đăng nhập.
  UserRole? get role => me?.user.role;

  /// Chưa đăng nhập: vẫn dùng app ở chế độ khách.
  bool get isGuest => status == SessionStatus.signedOut;

  /// Về chế độ khách vì hết phiên (không phải tự đăng xuất).
  bool get expired => isGuest && notice == expiredNotice;

  /// Mở app: cấu hình và người dùng gọi song song, xử lý riêng từng kết quả.
  /// Có cấu hình là luôn giữ lại; token hết hạn (401) hoặc tài khoản bị khoá (403)
  /// thì vào chế độ khách; thiếu cấu hình thì hiện "Thử lại", không quay mãi.
  Future<void> start() async {
    status = SessionStatus.starting;
    error = '';
    offline = false;
    notifyListeners();
    try {
      lastPhone = await _store.readLastPhone();
      lastRole = _known(await _store.readRole());
      _api.appRole = lastRole == UserRole.appraiser
          ? UserRole.appraiser.api
          : null;
      _api.token = await _store.readToken();
    } on Exception {
      return _fail('Không mở được phiên đăng nhập trên máy này, thử lại nhé.');
    }
    final configCall = _settle(_repository.config());
    final meCall = _api.token == null ? null : _settle(_repository.me());
    final (config, configError) = await configCall;
    final (me, meError) = meCall == null ? (null, null) : await meCall;
    if (config != null) this.config = config;
    switch (meError) {
      // Token hết hạn: ApiClient đã gọi signOut(expired: true), vào chế độ khách.
      case null || ApiException(isUnauthorized: true):
        break;
      // Tài khoản bị khoá / đang xác minh lại: bỏ phiên, vào chế độ khách và báo lý do,
      // không kẹt ở màn "Thử lại" (thử lại vẫn 403).
      case ApiException(status: 403, :final message):
        await signOut(notice: message);
      case final Object e:
        if (await _startOffline(null)) return;
        return _fail(errorText(e));
    }
    if (this.config == null) {
      if (configError != null && await _startOffline(me)) return;
      return _fail(errorText(configError ?? const ApiException.badData()));
    }
    if (me != null && _api.token != null) this.me = me;
    status = this.me == null ? SessionStatus.signedOut : SessionStatus.signedIn;
    notifyListeners();
  }

  /// Lỗi mạng lúc mở app mà còn phiên: vào bằng bản nhớ trên máy để vẫn chụp được.
  /// Không có bản nhớ thì false (hiện màn lỗi như cũ).
  Future<bool> _startOffline(MeModel? fresh) async {
    if (_api.token == null) return false;
    final config = this.config ?? await _repository.savedConfig();
    final me = fresh ?? await _repository.savedMe();
    if (config == null || me == null) return false;
    this.config = config;
    this.me = me;
    offline = true;
    status = SessionStatus.signedIn;
    notifyListeners();
    return true;
  }

  void _fail(String message) {
    error = message;
    status = SessionStatus.failed;
    notifyListeners();
  }

  /// Chờ một lời gọi, trả về kết quả hoặc lỗi thay vì ném.
  static Future<(T?, Object?)> _settle<T>(Future<T> call) async {
    try {
      return (await call, null);
    } on Object catch (e) {
      return (null, e);
    }
  }

  /// [as]: ô vai trò đã chọn khi đăng nhập; ô "Thẩm định" được nhớ để lần sau chọn sẵn.
  Future<void> signIn(String token, String phone, {UserRole? as}) async {
    _api.appRole = as == UserRole.appraiser ? UserRole.appraiser.api : null;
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
    final user = me?.user;
    final signedRole = as == UserRole.appraiser && (user?.canAppraise ?? false)
        ? UserRole.appraiser
        : user?.role;
    if (signedRole != UserRole.appraiser) _api.appRole = null;
    if (signedRole != null && signedRole != UserRole.other) {
      await _store.writeRole(signedRole.api);
      lastRole = signedRole;
    }
    notice = '';
    offline = false;
    status = SessionStatus.signedIn;
    notifyListeners();
  }

  Future<void> refresh() async {
    final next = await _repository.me();
    if (status != SessionStatus.signedIn) return; // đã đăng xuất trong lúc chờ
    me = next;
    notifyListeners();
  }

  /// Bỏ câu báo đã hiện (rời trang đăng nhập); không báo listener vì có thể gọi trong dispose.
  void clearNotice() => notice = '';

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
    final leaving = me?.user.id;
    _api.token = null;
    _api.appRole = null;
    me = null;
    offline = false;
    this.notice = expired ? expiredNotice : notice;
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
    await _repository.forgetMe();
    // Hết phiên thì giữ ảnh chưa gửi để đăng nhập lại gửi tiếp.
    if (!expired && leaving != null) await onLeave?.call(leaving);
  }

  static UserRole? _known(String value) => switch (UserRole.fromApi(value)) {
    UserRole.other => null,
    final role => role,
  };
}
