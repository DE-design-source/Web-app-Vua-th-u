import 'dart:async';

import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:buildmap/features/dossier/pages/dossier_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

/// Mở trang chi tiết hồ sơ 12 đè lên một trang gốc để có thể quay lại.
/// Route có tên được mở từ trang sẽ ghi vào [routes].
Future<FakeDossierRepository> openDossierPage(
  WidgetTester tester, {
  FakeDossierRepository? repository,
  Size size = const Size(390, 844),
  ThemeData? theme,
  List<String>? routes,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = repository ?? FakeDossierRepository();
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      theme: theme ?? AppTheme.light,
      home: const SizedBox.shrink(),
      onGenerateRoute: (settings) {
        routes?.add(settings.name ?? '');
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SizedBox.shrink(),
        );
      },
    ),
  );
  unawaited(
    navigator.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => DossierPage(
          controller: DossierDetailController(repo, 12),
          config: AppConfigModel.fromJson(configJson),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}
