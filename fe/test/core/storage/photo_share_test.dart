import 'dart:io';

import 'package:buildmap/core/storage/photo_share.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const MethodChannel _shareChannel = MethodChannel(
  'dev.fluttercommunity.plus/share',
);
const MethodChannel _pathChannel = MethodChannel(
  'plugins.flutter.io/path_provider',
);

final List<({String name, Uint8List bytes})> _photos = [
  (name: 'nhat-ky-1.jpg', bytes: Uint8List.fromList([1, 2])),
  (name: 'nhat-ky-2.jpg', bytes: Uint8List.fromList([3])),
];

/// Giả bảng chia sẻ của hệ thống; [fail] thì ném lỗi như máy không mở được.
List<Map<Object?, Object?>> _mockShare({bool fail = false}) {
  final calls = <Map<Object?, Object?>>[];
  final temp = Directory.systemTemp.createTempSync('photo_share_test');
  addTearDown(() => temp.deleteSync(recursive: true));
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_pathChannel, (_) async => temp.path);
  messenger.setMockMethodCallHandler(_shareChannel, (call) async {
    if (fail) throw PlatformException(code: 'busy');
    calls.add(call.arguments as Map<Object?, Object?>);
    return 'dev.fluttercommunity.plus/share/dismissed';
  });
  addTearDown(() {
    messenger.setMockMethodCallHandler(_pathChannel, null);
    messenger.setMockMethodCallHandler(_shareChannel, null);
  });
  return calls;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'app: không cần nút lưu qua bảng chia sẻ (ảnh đã tự lưu vào máy)',
    () async {
      const share = DevicePhotoShare();
      expect(share.isSupported, isFalse);
      expect(await share.share([(name: 'a.jpg', bytes: Uint8List(1))]), '');
    },
  );

  test(
    'Chia sẻ trên app: mở bảng của hệ thống với đủ ảnh, neo vào nút',
    () async {
      final calls = _mockShare();
      const share = SystemPhotoShare();
      expect(share.isSupported, isTrue);
      final problem = await share.share(
        _photos,
        origin: const Rect.fromLTWH(10, 20, 100, 52),
      );
      expect(problem, '');
      final args = calls.single;
      final paths = (args['paths']! as List).cast<String>();
      expect(paths.map((p) => p.split('/').last), [
        'nhat-ky-1.jpg',
        'nhat-ky-2.jpg',
      ]);
      expect(File(paths.first).readAsBytesSync(), [1, 2]);
      expect(args['mimeTypes'], ['image/jpeg', 'image/jpeg']);
      expect(args['originY'], 20);
    },
  );

  test('Chia sẻ trên app: không mở được thì trả câu báo', () async {
    _mockShare(fail: true);
    expect(
      await const SystemPhotoShare().share(_photos),
      'Chưa mở được bảng chia sẻ, bấm lại nút nhé.',
    );
  });

  test('không có ảnh: không mở bảng', () async {
    final calls = _mockShare();
    expect(await const SystemPhotoShare().share(const []), '');
    expect(calls, isEmpty);
  });
}
