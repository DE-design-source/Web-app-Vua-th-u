import 'dart:convert';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/utils/json_reader.dart';
import 'package:buildmap/features/dossier/shot_model.dart';

/// Kết quả AI kiểm 1 ảnh trước khi nộp: [problems] rỗng là đạt; [ai] false khi AI chưa đọc được (xem lại lúc tải lên).
class PhotoCheckResult {
  const PhotoCheckResult({required this.problems, required this.ai});

  factory PhotoCheckResult.fromJson(Json json) => PhotoCheckResult(
    problems: [for (final p in json['problems'] as List? ?? const []) '$p'],
    ai: json['ai'] == true,
  );

  final List<String> problems;
  final bool ai;
}

abstract interface class PhotoCheckRepository {
  Future<PhotoCheckResult> check(ShotModel shot);
}

/// `POST /photos/check`: AI kiểm 1 ảnh vừa chụp (giờ, vị trí, ảnh trùng, có phải công trình).
/// Máy chủ nhớ kết quả theo file: lúc tải lên đúng file đó thì không đọc lại.
class ApiPhotoCheckRepository implements PhotoCheckRepository {
  const ApiPhotoCheckRepository(this._api);

  final ApiClient _api;

  @override
  Future<PhotoCheckResult> check(ShotModel shot) async {
    final position = shot.position;
    final meta = {
      ...shot.metaJson(),
      if (position != null) 'acc': position.accuracy.round(),
    };
    final result = await _api.upload(
      '/photos/check',
      [UploadFile(name: shot.name, bytes: shot.bytes)],
      field: 'file',
      fields: {'meta': jsonEncode(meta)},
    );
    return PhotoCheckResult.fromJson(result.map);
  }
}
