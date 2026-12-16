import 'package:buildmap/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';
import '../dossier_page_harness.dart';
import '../fake_dossier_repository.dart';

Map<String, Object?> _withVideo() => {
  ...detailJson(),
  'videos': [
    {
      'id': 5,
      'house_id': 12,
      'mime': 'video/mp4',
      'size': 731136,
      'created_at': '2026-12-01T10:00:00+07:00',
      'src': '/api/v1/videos/5?e=1&s=x',
    },
  ],
};

void main() {
  testWidgets(
    'xoá video xong mà tải lại lỗi: không báo lỗi đỏ, nhắc kéo xuống làm mới',
    (tester) async {
      final repository = FakeDossierRepository()..detailData = _withVideo;
      await openDossierPage(tester, repository: repository);
      repository.detailData = () => throw const ApiException.network();

      final delete = find.byTooltip('Xoá video 1');
      await tester.ensureVisible(delete);
      await tester.pumpAndSettle();
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xoá video'));
      await tester.pumpAndSettle();

      expect(repository.calls, contains('deleteVideo 5'));
      expect(
        find.text('Đã xong, chưa tải lại được, kéo xuống để làm mới.'),
        findsOneWidget,
      );
      expect(find.text(const ApiException.network().message), findsNothing);
    },
  );
}
