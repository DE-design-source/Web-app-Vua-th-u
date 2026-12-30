import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui';

import 'package:buildmap/core/storage/photo_share.dart';

@JS('navigator')
external _Navigator get _navigator;

extension type _Navigator._(JSObject _) implements JSObject {
  @JS('canShare')
  external JSFunction? get canShareFunction;
  external bool canShare(_ShareData data);
  external JSPromise<JSAny?> share(_ShareData data);
}

extension type _ShareData._(JSObject _) implements JSObject {
  external factory _ShareData({JSArray<_File> files});
}

extension type _FileOptions._(JSObject _) implements JSObject {
  external factory _FileOptions({String type});
}

@JS('File')
extension type _File._(JSObject _) implements JSObject {
  external factory _File(
    JSArray<JSAny> parts,
    String name,
    _FileOptions options,
  );
}

class DevicePhotoShare implements PhotoShare {
  const DevicePhotoShare();

  @override
  bool get isSupported => _navigator.canShareFunction != null;

  @override
  Future<String> share(
    List<({String name, Uint8List bytes})> photos, {
    Rect? origin,
  }) async {
    if (photos.isEmpty) return '';
    final data = _ShareData(
      files: [
        for (final p in photos)
          _File([p.bytes.toJS].toJS, p.name, _FileOptions(type: 'image/jpeg')),
      ].toJS,
    );
    if (!_navigator.canShare(data)) {
      return 'Trình duyệt này không lưu được ảnh. Mở bằng Safari hoặc Chrome.';
    }
    try {
      await _navigator.share(data).toDart;
      return '';
    } on Object catch (e) {
      // Người dùng đóng bảng chia sẻ: không phải lỗi.
      if ('$e'.contains('AbortError')) return '';
      return 'Chưa mở được bảng lưu ảnh, bấm lại nút nhé.';
    }
  }
}

/// Nút "Chia sẻ" của nhà thầu: trên web dùng chung bảng chia sẻ của trình duyệt.
class SystemPhotoShare extends DevicePhotoShare {
  const SystemPhotoShare();
}
