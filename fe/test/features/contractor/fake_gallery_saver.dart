import 'dart:typed_data';

import 'package:buildmap/core/storage/gallery_saver.dart';

/// Thư viện ảnh giả: ghi lại ảnh đã lưu; đặt [error] để lần lưu sau ném lỗi.
class FakeGallerySaver implements GallerySaver {
  FakeGallerySaver({this.isSupported = true});

  @override
  final bool isSupported;
  final List<({String name, Uint8List bytes})> saved = [];
  GallerySaveException? error;

  @override
  Future<void> saveImage(Uint8List bytes, {required String name}) async {
    final e = error;
    if (e != null) throw e;
    saved.add((name: name, bytes: bytes));
  }
}
