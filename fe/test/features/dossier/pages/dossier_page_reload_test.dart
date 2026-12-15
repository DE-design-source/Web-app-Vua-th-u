import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../dossier_page_harness.dart';
import '../fake_dossier_repository.dart';

Map<String, Object?> Function() _house(Map<String, Object?> change) => () {
  final base = detailJson();
  return {
    ...base,
    'house': {...base['house']! as Map<String, Object?>, ...change},
  };
};

String _name(WidgetTester tester) => tester
    .widgetList<AppTextField>(find.byType(AppTextField))
    .firstWhere((f) => f.label == 'Tên nhà thầu')
    .controller
    .text;

void main() {
  testWidgets('kéo tải lại đúng lúc AI vừa đọc xong: ô trống được điền', (
    tester,
  ) async {
    final repository = FakeDossierRepository()
      ..detailData = _house({'ai_state': 'xong', 'contractor_name': ''});
    await openDossierPage(tester, repository: repository);
    expect(_name(tester), isEmpty);

    repository.detailData = _house({
      'ai_state': 'xong',
      'contractor_name': 'CÔNG TY A',
    });
    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();
    expect(_name(tester), 'CÔNG TY A');
  });
}
