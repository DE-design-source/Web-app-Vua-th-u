import 'package:buildmap/features/dossier/shot_model.dart';

/// Lý do ảnh, video không được nhận, gom qua mọi lần bấm Xong cho tới khi người dùng xem.
class CaptureRejects {
  final Map<ShotModel, int> _numbers = Map.identity();
  final List<String> notes = [];

  /// Đánh số ảnh theo thứ tự chụp; ảnh tải dở lần trước giữ số cũ.
  void number(List<ShotModel> shots) {
    for (final s in shots) {
      _numbers.putIfAbsent(s, () => _numbers.length + 1);
    }
  }

  /// Câu báo khi chưa tạo được hồ sơ vì không ảnh nào được nhận; báo rồi thì bỏ các lý do cũ.
  String takeNoDossier(bool hadShots, bool hasVideos) {
    const why = 'Video chưa tải: hồ sơ cần ít nhất 1 ảnh được nhận.';
    if (!hadShots) return why;
    final base = notes.isEmpty
        ? 'Không ảnh nào được nhận.'
        : 'Không ảnh nào được nhận:\n${notes.join('\n')}';
    notes.clear();
    return hasVideos ? '$base\n$why' : base;
  }

  /// Máy chủ báo "tên file: lý do"; đổi tên file thành số ảnh để biết ảnh nào.
  void add(Iterable<String> messages, [List<ShotModel> batch = const []]) {
    final left = [...batch];
    for (final message in messages) {
      final at = left.indexWhere((s) => message.startsWith('${s.name}: '));
      if (at < 0) {
        notes.add(message);
        continue;
      }
      final shot = left.removeAt(at);
      final label = '${_numbers[shot] ?? 0}'.padLeft(2, '0');
      notes.add('Ảnh $label: ${message.substring(shot.name.length + 2)}');
    }
  }
}
