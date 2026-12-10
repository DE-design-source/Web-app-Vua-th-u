import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/features/contractor/pages/contractor_capture_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_project_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_projects_page.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_top_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'contractor_shell_test.dart' show contractorServer, openContractorApp;

Future<void> _pumpCamera(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  testWidgets(
    'chụp nhật ký từ trang dự án: có thanh tab, bấm tab thì về đúng tab',
    (tester) async {
      await openContractorApp(tester, contractorServer());
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      unawaited(nav.pushNamed(AppRoutes.ntProject(5)));
      await _pumpCamera(tester);
      unawaited(nav.pushNamed(AppRoutes.ntCaptureFor(5)));
      await _pumpCamera(tester);
      expect(find.byType(ContractorCapturePage), findsOneWidget);
      expect(find.text('Khám phá'), findsOneWidget);
      final close = tester.widget<NtCaptureTopBar>(
        find.byType(NtCaptureTopBar),
      );
      expect(close.onClose, isNotNull, reason: 'Đóng để về lại dự án');

      await tester.tap(find.text('Dự án').last);
      await _pumpCamera(tester);
      expect(
        find.byType(ContractorCapturePage, skipOffstage: false),
        findsNothing,
      );
      expect(
        find.byType(ContractorProjectPage, skipOffstage: false),
        findsNothing,
      );
      expect(find.byType(ContractorProjectsPage), findsOneWidget);
    },
  );
}
