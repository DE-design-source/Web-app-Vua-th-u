import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/features/support/support_repository.dart';
import 'package:buildmap/shared/ui/app_photo.dart';

import 'support_json.dart';

/// Bản giả của chat hỗ trợ: dữ liệu dựng từ JSON mẫu, ghi lại các lần gọi.
class FakeSupportRepository implements SupportRepository {
  FakeSupportRepository({
    List<SupportThread>? threads,
    SupportConversation? conversation,
    this.unreadValue = const SupportUnread(count: 0, latest: null),
    List<SupportHouse>? houses,
  }) : threadList = threads ?? [SupportThread.fromJson(threadJson())],
       conversation =
           conversation ?? SupportConversation.fromJson(conversationJson()),
       houseList = houses ?? [SupportHouse.fromJson(houseJson())];

  List<SupportThread> threadList;
  SupportConversation conversation;
  SupportUnread unreadValue;
  List<SupportHouse> houseList;

  /// Lỗi trả cho mọi lần gọi kế tiếp; null là thành công.
  ApiException? failure;

  final List<String> calls = [];
  final List<String> queries = [];
  final List<String> sent = [];
  ({String topic, String text, int? houseId})? created;
  (int, String)? rated;

  void _check(String call) {
    calls.add(call);
    final f = failure;
    if (f != null) throw f;
  }

  @override
  Future<List<SupportThread>> threads({String query = ''}) async {
    _check('threads');
    queries.add(query);
    return threadList;
  }

  @override
  Future<SupportConversation> create({
    required String topic,
    required String text,
    int? houseId,
  }) async {
    _check('create');
    created = (topic: topic, text: text, houseId: houseId);
    return conversation;
  }

  @override
  Future<SupportConversation> open(int id) async {
    _check('open $id');
    return conversation;
  }

  @override
  Future<SupportMessage> send(int id, String text) async {
    _check('send $id');
    sent.add(text);
    final message = SupportMessage.fromJson(messageJson(id: 99, body: text));
    conversation = SupportConversation(
      thread: conversation.thread,
      messages: [...conversation.messages, message],
      hours: conversation.hours,
    );
    return message;
  }

  @override
  Future<SupportMessage> sendPhoto(
    int id,
    UploadFile photo,
    String text,
  ) async {
    _check('photo $id');
    return SupportMessage.fromJson(
      messageJson(id: 98, body: text, photo: true),
    );
  }

  @override
  Future<void> rate(int id, int rating, String note) async {
    _check('rate $id');
    rated = (rating, note);
  }

  @override
  Future<void> reopen(int id) async => _check('reopen $id');

  @override
  Future<SupportUnread> unread() async {
    _check('unread');
    return unreadValue;
  }

  @override
  Future<List<SupportHouse>> houses() async {
    _check('houses');
    return houseList;
  }

  @override
  AppPhotoSource photo(int messageId, {bool small = true}) =>
      AppPhotoSource('http://test/photo/$messageId', const {});
}
