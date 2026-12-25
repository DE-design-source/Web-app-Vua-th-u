import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/utils/json_reader.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/shared/ui/app_photo.dart';

/// Chat hỗ trợ: câu hỏi của người đang đăng nhập (CTV hoặc nhà thầu).
abstract interface class SupportRepository {
  Future<List<SupportThread>> threads({String query = ''});

  /// Câu hỏi mới; [houseId] chỉ với chủ đề "Một hồ sơ".
  Future<SupportConversation> create({
    required String topic,
    required String text,
    int? houseId,
  });

  /// Mở câu hỏi; máy chủ đánh dấu đã đọc.
  Future<SupportConversation> open(int id);
  Future<SupportMessage> send(int id, String text);
  Future<SupportMessage> sendPhoto(int id, UploadFile photo, String text);
  Future<void> rate(int id, int rating, String note);
  Future<void> reopen(int id);
  Future<SupportUnread> unread();

  /// Hồ sơ của CTV để chọn khi hỏi, hồ sơ chưa xong lên đầu.
  Future<List<SupportHouse>> houses();

  /// Ảnh của một tin, tải kèm header đăng nhập.
  AppPhotoSource photo(int messageId, {bool small = true});
}

class ApiSupportRepository implements SupportRepository {
  const ApiSupportRepository(this._api);

  final ApiClient _api;

  /// Máy chủ trả `null` khi chưa có dòng nào.
  static List<T> _rows<T>(ApiResult result, T Function(Json) f) =>
      result.data == null ? <T>[] : result.list.map(f).toList();

  @override
  Future<List<SupportThread>> threads({String query = ''}) async => _rows(
    await _api.get(
      '/support/threads',
      query: {if (query.trim().isNotEmpty) 'q': query.trim()},
    ),
    SupportThread.fromJson,
  );

  @override
  Future<SupportConversation> create({
    required String topic,
    required String text,
    int? houseId,
  }) async => SupportConversation.fromJson(
    (await _api.post('/support/threads', {
      'topic': topic,
      'text': text,
      'house_id': ?houseId,
    })).map,
  );

  @override
  Future<SupportConversation> open(int id) async =>
      SupportConversation.fromJson(
        (await _api.get('/support/threads/$id')).map,
      );

  @override
  Future<SupportMessage> send(int id, String text) async =>
      SupportMessage.fromJson(
        (await _api.post('/support/threads/$id/messages', {'text': text})).map,
      );

  @override
  Future<SupportMessage> sendPhoto(
    int id,
    UploadFile photo,
    String text,
  ) async => SupportMessage.fromJson(
    (await _api.upload(
      '/support/threads/$id/messages',
      [photo],
      fields: {'text': text},
      field: 'photo',
    )).map,
  );

  @override
  Future<void> rate(int id, int rating, String note) =>
      _api.post('/support/threads/$id/rate', {'rating': rating, 'note': note});

  @override
  Future<void> reopen(int id) => _api.post('/support/threads/$id/reopen');

  @override
  Future<SupportUnread> unread() async =>
      SupportUnread.fromJson((await _api.get('/support/unread')).map);

  @override
  Future<List<SupportHouse>> houses() async =>
      _rows(await _api.get('/support/houses'), SupportHouse.fromJson);

  @override
  AppPhotoSource photo(int messageId, {bool small = true}) => AppPhotoSource(
    _api
        .uri(
          '/support/messages/$messageId/photo',
          small ? const {'small': '1'} : const {},
        )
        .toString(),
    _api.authHeaders,
  );
}
