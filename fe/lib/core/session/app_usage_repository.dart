import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';

enum AppUsageKind {
  open('open'),
  close('close');

  const AppUsageKind(this.wire);

  final String wire;
}

/// Một lần báo dùng app gửi `POST /public/app-usage`.
class AppUsageEvent {
  const AppUsageEvent({
    required this.installId,
    required this.kind,
    required this.appVersion,
    this.seconds = 0,
    this.platform,
    this.osVersion,
    this.pushToken,
  });

  final String installId;
  final AppUsageKind kind;

  /// Chỉ gửi với [AppUsageKind.close]: số giây app ở màn hình trước.
  final int seconds;

  /// `android`, `ios`, `web`; null với nền tảng khác (không gửi).
  final String? platform;
  final String appVersion;
  final String? osVersion;

  /// Mã nhận thông báo (FCM); null hoặc trống thì máy chủ giữ mã cũ.
  final String? pushToken;

  Map<String, Object?> toJson() => {
    'install_id': installId,
    'event': kind.wire,
    if (kind == AppUsageKind.close) 'seconds': seconds,
    'platform': ?platform,
    'app_version': appVersion,
    'os_version': ?osVersion,
    if (pushToken case final token? when token.isNotEmpty) 'push_token': token,
  };
}

abstract interface class AppUsageRepository {
  /// true khi máy chủ đã nhận; lỗi mạng, lỗi máy chủ trả false, không ném lỗi.
  Future<bool> send(AppUsageEvent event);
}

/// ApiClient tự gắn token khi đã đăng nhập: máy chủ gắn máy này với tài khoản.
class ApiAppUsageRepository implements AppUsageRepository {
  const ApiAppUsageRepository(this._api);

  final ApiClient _api;

  @override
  Future<bool> send(AppUsageEvent event) async {
    try {
      await _api.post('/public/app-usage', event.toJson());
      return true;
    } on ApiException {
      // Báo dùng app chỉ để thống kê: mất mạng, máy chủ lỗi thì bỏ qua, không làm phiền người dùng.
      return false;
    }
  }
}
