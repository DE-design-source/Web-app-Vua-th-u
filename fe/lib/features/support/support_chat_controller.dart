import 'dart:async';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/features/support/support_repository.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:flutter/foundation.dart';

/// Một câu hỏi đang mở: tải tin, gửi tin / ảnh, đánh giá, mở lại; tự tải lại khi đang xem.
class SupportChatController extends ChangeNotifier {
  SupportChatController(this._repo, this.id, {SupportConversation? initial})
    : data = initial,
      loading = initial == null;

  /// Không có websocket: đang mở chat thì cứ chừng này tải lại.
  static const Duration pollEvery = Duration(seconds: 5);

  final SupportRepository _repo;
  final int id;
  Timer? _timer;
  bool _disposed = false;

  SupportConversation? data;
  bool loading;
  bool sending = false;
  String error = '';

  /// Lỗi của thao tác (gửi, đánh giá); trang báo rồi xoá.
  String actionError = '';

  SupportThread? get thread => data?.thread;
  List<SupportMessage> get messages => data?.messages ?? const [];

  AppPhotoSource photo(int messageId) => _repo.photo(messageId);

  /// [silent]: lượt tự tải lại, lỗi mạng không đổi màn hình.
  Future<void> load({bool silent = false}) async {
    if (!silent) {
      loading = data == null;
      error = '';
      _notify();
    }
    try {
      data = await _repo.open(id);
      error = '';
    } on ApiException catch (e) {
      if (!silent) error = e.message;
    }
    loading = false;
    _notify();
  }

  void startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(pollEvery, (_) {
      if (!sending) unawaited(load(silent: true));
    });
  }

  Future<bool> send(String text) {
    final body = text.trim();
    if (body.isEmpty) return Future.value(false);
    return _act(() => _add(_repo.send(id, body)));
  }

  Future<bool> sendPhoto(UploadFile photo, String text) =>
      _act(() => _add(_repo.sendPhoto(id, photo, text.trim())));

  Future<bool> rate(int rating, String note) =>
      _act(() => _repo.rate(id, rating, note.trim()));

  Future<bool> reopen() => _act(() => _repo.reopen(id));

  Future<void> _add(Future<SupportMessage> sent) async {
    final message = await sent;
    final current = data;
    if (current == null) return;
    data = SupportConversation(
      thread: current.thread,
      messages: [...current.messages, message],
      hours: current.hours,
    );
  }

  Future<bool> _act(Future<void> Function() action) async {
    if (sending) return false;
    sending = true;
    actionError = '';
    _notify();
    var ok = false;
    try {
      await action();
      ok = true;
    } on ApiException catch (e) {
      actionError = e.message;
    }
    sending = false;
    _notify();
    if (ok) await load(silent: true);
    return ok;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
