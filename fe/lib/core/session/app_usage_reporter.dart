import 'dart:async';

import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/session/app_usage_repository.dart';
import 'package:buildmap/core/storage/install_id_store.dart';
import 'package:flutter/foundation.dart';

/// Nguồn mã nhận thông báo (FCM); không có mã thì trả null.
abstract interface class PushTokenSource {
  Future<String?> read();
}

class NoPushTokenSource implements PushTokenSource {
  const NoPushTokenSource();

  @override
  Future<String?> read() async => null;
}

/// Nền tảng gửi lên máy chủ: `web`, `android`, `ios`; nền tảng khác trả null.
String? currentUsagePlatform() {
  if (kIsWeb) return 'web';
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    _ => null,
  };
}

/// Báo máy chủ mỗi lần mở app và thời gian app ở màn hình, để biết người tải app có dùng thật không.
/// Không chặn, không báo lỗi cho người dùng; gửi lỗi thì số giây cộng dồn sang lần đóng sau.
class AppUsageReporter {
  AppUsageReporter({
    required this._repository,
    required this._store,
    this._pushTokens = const NoPushTokenSource(),
    this._now = DateTime.now,
    String? platform,
    this._appVersion = Env.appVersion,
  }) : _platform = platform ?? currentUsagePlatform();

  /// Ở nền lâu hơn chừng này rồi quay lại mới tính là một lần mở mới
  /// (mở máy ảnh, chọn ảnh của hệ thống rồi quay lại thì không tính).
  static const Duration newOpenAfter = Duration(minutes: 5);

  /// Máy chủ kẹp `seconds` mỗi lần `close` ở 0..86400: gửi quá thì phần dư bị mất.
  static const int maxSecondsPerClose = 86400;

  final AppUsageRepository _repository;
  final InstallIdStore _store;
  final PushTokenSource _pushTokens;
  final DateTime Function() _now;
  final String? _platform;
  final String _appVersion;

  DateTime? _shownAt;
  DateTime? _hiddenAt;
  bool _started = false;

  /// Các lần gửi chạy lần lượt: số giây chưa gửi không bị cộng hai lần.
  Future<void> _queue = Future<void>.value();

  /// App vừa khởi động (đang ở màn hình).
  Future<void> start() {
    if (_started) return _queue;
    _started = true;
    _shownAt = _now();
    return _enqueue(_sendOpen);
  }

  /// App quay lại màn hình.
  Future<void> resume() {
    if (!_started) return start();
    if (_shownAt != null) return _queue;
    final now = _now();
    final hiddenAt = _hiddenAt;
    _shownAt = now;
    _hiddenAt = null;
    if (hiddenAt != null && now.difference(hiddenAt) < newOpenAfter) {
      return _queue;
    }
    return _enqueue(_sendOpen);
  }

  /// App rời màn hình (ẩn, xuống nền, bị đóng): gửi số giây vừa dùng.
  Future<void> pause() {
    final shownAt = _shownAt;
    if (shownAt == null) return _queue;
    final now = _now();
    _shownAt = null;
    _hiddenAt = now;
    final seconds = now.difference(shownAt).inSeconds;
    return _enqueue(() => _sendClose(seconds < 0 ? 0 : seconds));
  }

  Future<void> _enqueue(Future<void> Function() task) =>
      _queue = _queue.then((_) => _guard(task));

  Future<void> _guard(Future<void> Function() task) async {
    try {
      await task();
    } on Exception {
      // Kho trên máy hoặc nguồn mã thông báo lỗi: bỏ lần báo này, app vẫn chạy bình thường.
      return;
    }
  }

  /// Mỗi lần mở đọc lại mã FCM: mã đổi thì máy chủ nhận mã mới ngay lần mở sau.
  Future<void> _sendOpen() async => _repository.send(
    await _event(AppUsageKind.open, pushToken: await _readPushToken()),
  );

  /// Nguồn mã lỗi thì vẫn gửi open, không kèm mã (máy chủ giữ mã cũ).
  Future<String?> _readPushToken() async {
    try {
      return await _pushTokens.read();
    } on Exception {
      return null;
    }
  }

  /// Ghi số giây xuống máy trước khi gửi: app bị tắt giữa chừng thì lần sau gửi tiếp.
  /// Mỗi lần gửi tối đa [maxSecondsPerClose]; phần còn lại gửi ở lần đóng sau.
  Future<void> _sendClose(int seconds) async {
    final total = await _store.readUnsentSeconds() + seconds;
    await _store.writeUnsentSeconds(total);
    final batch = total > maxSecondsPerClose ? maxSecondsPerClose : total;
    final sent = await _repository.send(
      await _event(AppUsageKind.close, seconds: batch),
    );
    if (sent) await _store.writeUnsentSeconds(total - batch);
  }

  /// `close` không kèm mã: app đang xuống nền, không chờ Firebase (máy chủ giữ mã từ lần open).
  Future<AppUsageEvent> _event(
    AppUsageKind kind, {
    int seconds = 0,
    String? pushToken,
  }) async => AppUsageEvent(
    installId: await _store.readInstallId(),
    kind: kind,
    seconds: seconds,
    platform: _platform,
    appVersion: _appVersion,
    pushToken: pushToken,
  );
}
