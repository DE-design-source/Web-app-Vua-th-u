import 'package:buildmap/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

import '../dossier_page_harness.dart';
import '../fake_dossier_repository.dart';

void main() {
  testWidgets(
    'xoá ảnh xong mà tải lại lỗi: không báo lỗi đỏ, nhắc kéo xuống làm mới',
    (tester) async {
      final repository = FakeDossierRepository();
      await openDossierPage(tester, repository: repository);
      repository.detailData = () => throw const ApiException.network();

      final delete = find.byTooltip('Xoá ảnh 1');
      await tester.ensureVisible(delete);
      await tester.pumpAndSettle();
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xoá ảnh'));
      await tester.pumpAndSettle();

      expect(repository.calls, contains('deletePhoto 101'));
      expect(
        find.text('Đã xong, chưa tải lại được, kéo xuống để làm mới.'),
        findsOneWidget,
      );
      expect(find.text(const ApiException.network().message), findsNothing);
    },
  );
}
