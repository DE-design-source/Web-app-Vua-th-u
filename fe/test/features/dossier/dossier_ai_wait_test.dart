import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

/// Cấu hình AI ở trang Cấu hình web (góp ý slide 16/12/2026): máy chủ gửi `ai_wait` trong `/config`,
/// app hỏi lại kết quả AI đọc hồ sơ theo thời gian đó (ít nhất 3 phút như trước).
void main() {
  test('đọc ai_wait trong /config, thiếu thì 0', () {
    expect(
      AppConfigModel.fromJson({...configJson, 'ai_wait': 300}).aiWait,
      const Duration(minutes: 5),
    );
    final missing = Map<String, Object?>.of(configJson)..remove('ai_wait');
    expect(AppConfigModel.fromJson(missing).aiWait, Duration.zero);
  });

  test('số lần hỏi lại theo thời gian chờ AI của máy chủ', () {
    DossierDetailController make(Duration wait) =>
        DossierDetailController(FakeDossierRepository(), 12, aiWait: wait);
    // chưa có cấu hình / ngắn hơn 3 phút: như cũ, 45 lần mỗi 4 giây
    expect(make(Duration.zero).maxAiPolls, 45);
    expect(make(const Duration(seconds: 60)).maxAiPolls, 45);
    expect(DossierDetailController(FakeDossierRepository(), 12).maxAiPolls, 45);
    // máy chủ chờ AI 10 phút: app hỏi tới 10 phút
    expect(make(const Duration(minutes: 10)).maxAiPolls, 150);
  });
}
