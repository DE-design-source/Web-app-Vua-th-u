import 'dart:convert';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/storage/session_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'house_json.dart';

export 'house_json.dart';

class FakeSessionStore implements SessionStore {
  FakeSessionStore({this.token, this.phone = '', this.role = ''});

  String? token;
  String phone;
  String role;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String? value) async => token = value;

  @override
  Future<String> readLastPhone() async => phone;

  @override
  Future<void> writeLastPhone(String value) async => phone = value;

  @override
  Future<String> readRole() async => role;

  @override
  Future<void> writeRole(String value) async => role = value;
}

class FakeLocationService implements LocationService {
  const FakeLocationService([
    this.result = const LocationResult.ok(
      DevicePosition(lat: 16.05, lng: 108.2, accuracy: 6),
    ),
    this.granted = true,
  ]);

  final LocationResult result;

  /// Đã cho phép vị trí từ trước: [currentIfGranted] trả vị trí của [result].
  final bool granted;

  @override
  Future<LocationResult> current() async => result;

  @override
  Future<DevicePosition?> currentIfGranted() async =>
      granted ? result.position : null;

  @override
  Future<LocationProblem?> status() async =>
      granted ? null : (result.problem ?? LocationProblem.denied);

  @override
  Future<void> openSettings() async {}
}

typedef Reply = (int, Object?);

/// Máy chủ giả theo phong bì của máy chủ Vua Thầu; khoá là "METHOD /đường-dẫn" (không có /api/v1).
class FakeServer {
  final Map<String, Reply Function(http.Request request)> routes = {};
  final List<String> calls = [];

  ApiClient client() => ApiClient(
    baseUrl: 'http://test',
    client: MockClient((request) async {
      final path = request.url.path.replaceFirst('/api/v1', '');
      final key = '${request.method} $path';
      calls.add(key);
      final (status, body) =
          routes[key]?.call(request) ?? (404, error('Không tìm thấy $key'));
      return http.Response.bytes(
        body == null ? const [] : utf8.encode(jsonEncode(body)),
        status,
      );
    }),
  );

  void on(String key, Object? data, {int status = 200}) =>
      routes[key] = (_) => (status, ok(data));

  void fail(String key, int status, Map<String, Object?> body) =>
      routes[key] = (_) => (status, body);
}

Map<String, Object?> ok(Object? data) => {'success': true, 'data': data};

/// Lỗi của máy chủ: chỉ có câu báo tiếng Việt.
Map<String, Object?> error(String message) => {
  'success': false,
  'error': message,
};

const Map<String, Object?> configJson = {
  'statuses': {
    'nhap': {'label': 'Đang soạn', 'ctv_label': 'Chưa gửi', 'tone': 'draft'},
    'tra_lai': {
      'label': 'Trả lại, chờ CTV sửa',
      'ctv_label': 'Cần sửa lại',
      'tone': 'warn',
    },
    'cho_duyet': {
      'label': 'Chờ duyệt',
      'ctv_label': 'Đang chờ duyệt',
      'tone': 'wait',
    },
  },
  'status_order': ['nhap', 'tra_lai', 'cho_duyet'],
  'min_photos': 5,
  'max_photos': 20,
  'pay_min': 5,
  'pay': [0, 0, 0, 0, 0, 35000, 50000],
  'video_bonus': 10000,
  'stages': ['Xây phần thô', 'Hoàn thiện'],
  'banks': ['Vietcombank', 'ACB'],
  'reasons': <String>[],
  'google_client_id': '',
  'provinces': <Object>[],
  'ctv_kinds': <String>[],
  'nt_form': '',
};

const Map<String, Object?> moneyJson = {
  'paid': 350000,
  'owed': 175000,
  'approved': 2,
  'reviewing': 35000,
};

const Map<String, Object?> emptyBankJson = {'name': '', 'no': '', 'owner': ''};

const Map<String, Object?> meJson = {
  'user': {
    'id': 7,
    'username': '0900000001',
    'name': 'Nguyễn Văn A',
    'role': 'ctv',
    'bank': '',
    'locked': 0,
    'created_at': '2026-12-01T07:00:00+07:00',
    'updated_at': '2026-12-01T07:00:00+07:00',
  },
  'bank': emptyBankJson,
  'money': moneyJson,
  'todo': 1,
};

Map<String, Object?> payoutJson({int id = 3}) => {
  'id': id,
  'created_at': '2026-12-01T09:00:00+07:00',
  'ref': 'FT1',
  'house_count': 6,
  'total': 210000,
};

/// Máy chủ giả đủ dữ liệu để mở app.
FakeServer signedInServer() => FakeServer()
  ..on('GET /config', configJson)
  ..on('GET /me', meJson)
  ..on('GET /ctv/home', homeJson())
  ..on('GET /houses/12', detailJson())
  ..on('GET /geocode', {'address': '12 Lê Lợi, Hải Châu, Đà Nẵng'})
  ..on('GET /feedback/ask', {'ask': false, 'photos': 3})
  ..on('GET /ctv/map', {
    'mine': <Object>[],
    'others': <Object>[],
    'dup_days': 30,
  })
  ..on('GET /ctv/income', {
    'money': moneyJson,
    'bank': emptyBankJson,
    'user_bank': '',
    'pays': [payoutJson()],
    'adjustments': <Object>[],
  });
