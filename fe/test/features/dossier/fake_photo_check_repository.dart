import 'dart:async';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/photo_check_repository.dart';
import 'package:buildmap/features/dossier/shot_model.dart';

/// AI kiểm ảnh giả: lỗi theo tên ảnh trong [problems], ném lỗi mạng cho tên trong [failing].
class FakePhotoCheckRepository implements PhotoCheckRepository {
  final Map<String, List<String>> problems = {};
  final Set<String> failing = {};
  final List<String> checked = [];

  /// Khác null thì mỗi lần kiểm chờ cổng này mở.
  Completer<void>? gate;

  @override
  Future<PhotoCheckResult> check(ShotModel shot) async {
    checked.add(shot.name);
    await gate?.future;
    if (failing.contains(shot.name)) throw const ApiException.network();
    return PhotoCheckResult(
      problems: problems[shot.name] ?? const [],
      ai: true,
    );
  }
}
