import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_model.dart';
import 'package:buildmap/features/dossier/dossier_price_model.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:buildmap/features/dossier/shot_model.dart';

import '../../support/fakes.dart';

class FakeDossierRepository implements DossierRepository {
  final List<String> calls = [];

  /// request_id gửi kèm mỗi lần tạo hồ sơ.
  final List<String> createIds = [];
  ApiException? nextError;

  /// Thông tin công trình gửi kèm lần lưu / gửi duyệt gần nhất.
  DossierFields? sent;
  bool rejectAll = false;

  /// Dữ liệu `detail` trả về; mặc định là [detailJson].
  Map<String, Object?> Function() detailData = detailJson;

  void _call(String name) {
    calls.add(name);
    final e = nextError;
    nextError = null;
    if (e != null) throw e;
  }

  @override
  Future<DossierHomeModel> home(String tab, {int offset = 0}) async {
    _call(offset > 0 ? 'home $tab +$offset' : 'home $tab');
    return DossierHomeModel.fromJson(homeJson());
  }

  @override
  Future<DossierDetailModel> detail(int id) async {
    _call('detail');
    return DossierDetailModel.fromJson(detailData());
  }

  @override
  Future<DossierPriceModel> price(int id) async {
    _call('price');
    return DossierPriceModel.fromJson({
      'id': id,
      'lines': [
        {'label': 'Đủ 5 ảnh đạt', 'amount': 35000, 'group': 'base'},
        {'label': 'Có video công trình', 'amount': 10000, 'group': 'more'},
        {'label': 'Thưởng / trừ', 'amount': -5000, 'group': 'adjust'},
      ],
      'amount': 45000,
      'adjust': -5000,
      'total': 40000,
      'priced_at': '2026-12-04T03:00:00Z',
    });
  }

  /// Bản đã tải mà controller đưa kèm khi lưu / gửi (để chỉ gửi ô đã đổi).
  DossierFields? sentBase;

  /// Khi khác null, `save` chờ tới khi future này xong (giữ trạng thái bận).
  Future<void>? saveGate;

  @override
  Future<DossierDetailModel> save(
    int id,
    DossierFields fields, {
    DossierFields? base,
  }) async {
    sent = fields;
    sentBase = base;
    _call('save');
    await saveGate;
    return DossierDetailModel.fromJson(detailJson());
  }

  @override
  Future<DossierDetailModel> submit(
    int id,
    DossierFields fields, {
    DossierFields? base,
  }) async {
    sent = fields;
    sentBase = base;
    _call('submit');
    return DossierDetailModel.fromJson(
      detailJson(status: 'cho_duyet', editable: false),
    );
  }

  @override
  Future<UploadResultModel> create(
    List<ShotModel> shots, {
    String requestId = '',
  }) async {
    _call('create ${shots.length}');
    createIds.add(requestId);
    if (rejectAll) {
      return const UploadResultModel(
        dossierId: null,
        added: 0,
        messages: ['ảnh hỏng'],
        message: 'Không ảnh nào được nhận, xem lý do bên dưới.',
      );
    }
    return UploadResultModel(
      dossierId: 12,
      added: shots.length,
      messages: const [],
    );
  }

  @override
  Future<UploadResultModel> addPhotos(int id, List<ShotModel> shots) async {
    _call('add ${shots.length}');
    return UploadResultModel(
      dossierId: id,
      added: shots.length,
      messages: const ['trùng'],
    );
  }

  /// `checkPhoto` chờ future này (nếu có) rồi trả [checkProblems].
  Future<void>? checkGate;
  List<String> checkProblems = const [];

  @override
  Future<List<String>> checkPhoto(ShotModel shot) async {
    _call('check ${shot.name}');
    await checkGate;
    return checkProblems;
  }

  @override
  Future<void> deletePhoto(int id, int photoId) async =>
      _call('deletePhoto $photoId');

  /// Tên file video đã gửi qua `addVideo`, theo thứ tự.
  final List<String> videoNames = [];

  @override
  Future<UploadResultModel> addVideo(int id, UploadFile file) async {
    _call('addVideo');
    videoNames.add(file.name);
    return UploadResultModel(dossierId: id, added: 1, messages: const []);
  }

  @override
  Future<void> deleteVideo(int id, int videoId) async =>
      _call('deleteVideo $videoId');

  @override
  String photoUrl(int photoId, {bool card = false}) =>
      'http://test/photos/$photoId${card ? '?size=card' : ''}';

  @override
  Uri videoUri(String path) => Uri.parse('http://test$path');

  @override
  Map<String, String> get photoHeaders => const {};

  /// Khác null thì `geocode` ném lỗi này (vd. khách chưa đăng nhập).
  ApiException? geocodeError;

  @override
  Future<String> geocode(double lat, double lng) async {
    final e = geocodeError;
    if (e != null) throw e;
    return '12 Lê Lợi, Hải Châu, Đà Nẵng';
  }
}
