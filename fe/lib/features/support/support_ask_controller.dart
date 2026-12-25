import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/features/support/support_repository.dart';
import 'package:buildmap/features/support/support_topics.dart';
import 'package:flutter/foundation.dart';

/// Bước 2 của câu hỏi mới: chọn hồ sơ (chủ đề "Một hồ sơ"), nhập câu hỏi, gửi.
class SupportAskController extends ChangeNotifier {
  SupportAskController(this._repo, {required this.topic, this.houseId});

  final SupportRepository _repo;
  final String topic;
  bool _disposed = false;

  int? houseId;
  List<SupportHouse> houses = const [];
  bool housesLoading = false;
  String housesError = '';
  bool sending = false;
  String error = '';

  bool get needsHouse => topic == supportHouseTopic;

  SupportHouse? get house => houses.where((h) => h.id == houseId).firstOrNull;

  Future<void> loadHouses() async {
    if (!needsHouse) return;
    housesLoading = true;
    housesError = '';
    _notify();
    try {
      houses = await _repo.houses();
      houseId ??= houses.firstOrNull?.id;
    } on ApiException catch (e) {
      housesError = e.message;
    }
    housesLoading = false;
    _notify();
  }

  void selectHouse(int id) {
    houseId = id;
    _notify();
  }

  /// Gửi câu hỏi; trả câu hỏi vừa tạo, null khi lỗi ([error]).
  Future<SupportConversation?> submit(String text) async {
    if (sending) return null;
    final body = text.trim();
    if (body.isEmpty) {
      error = 'Nhập câu hỏi.';
      _notify();
      return null;
    }
    sending = true;
    error = '';
    _notify();
    SupportConversation? created;
    try {
      created = await _repo.create(
        topic: topic,
        text: body,
        houseId: needsHouse ? houseId : null,
      );
    } on ApiException catch (e) {
      error = e.message;
    }
    sending = false;
    _notify();
    return created;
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
