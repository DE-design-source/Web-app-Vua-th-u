import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/widgets/project_card.dart';
import 'package:buildmap/features/contractor/widgets/project_company_card.dart';
import 'package:buildmap/features/contractor/widgets/project_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../contractor_json.dart';

final _big = NtProject.fromJson({
  ...ntProjectJson(),
  'logs': 1200,
  'photos': 12500,
  'videos': 1001,
});

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

void main() {
  testWidgets('thẻ công ty: số dự án, nhật ký có dấu chấm hàng nghìn', (
    tester,
  ) async {
    await _pump(
      tester,
      const ProjectCompanyCard(
        company: 'Hùng Phát',
        regions: '',
        projects: 1500,
        logs: 23000,
      ),
    );
    expect(find.text('1.500'), findsOneWidget);
    expect(find.text('23.000'), findsOneWidget);
  });

  testWidgets('tiến độ: ngày, nhật ký, ảnh, video có dấu chấm hàng nghìn', (
    tester,
  ) async {
    await _pump(tester, ProjectProgress(project: _big, days: 1100));
    for (final value in ['1.100', '1.200', '12.500', '1.001']) {
      expect(find.text(value), findsOneWidget);
    }
  });

  testWidgets('thẻ dự án: số ảnh, số ngày có dấu chấm hàng nghìn', (
    tester,
  ) async {
    await _pump(
      tester,
      SizedBox(
        width: 200,
        child: ProjectCard(
          project: _big,
          cover: null,
          days: 1100,
          onTap: () {},
        ),
      ),
    );
    expect(find.text('12.500 ảnh'), findsOneWidget);
    expect(find.text('Phường Hải Châu · 1.100 ngày'), findsOneWidget);
  });
}
