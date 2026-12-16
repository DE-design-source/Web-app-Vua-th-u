import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/login_link_model.dart';
import 'package:buildmap/features/auth/pages/role_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'Thẩm định viên ngay dưới Cộng tác viên: về màn nhập SĐT với ô thẩm định',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const RolePage(phone: '0912345678'),
          onGenerateRoute: (settings) {
            pushed.add(settings);
            return MaterialPageRoute<void>(builder: (_) => const SizedBox());
          },
        ),
      );
      await tester.pumpAndSettle();

      final card = find.text('Thẩm định viên');
      await tester.ensureVisible(card);
      expect(
        find.text('Chấm điểm thẩm định công trình cho Vua Thầu'),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('Cộng tác viên')).dy,
        lessThan(tester.getTopLeft(card).dy),
      );
      await tester.tap(card);
      await tester.pump();
      await tester.tap(find.text('Tiếp tục'));
      await tester.pumpAndSettle();

      expect(pushed.single.name, AppRoutes.login);
      expect(
        pushed.single.arguments,
        isA<LoginLinkModel>()
            .having((l) => l.role, 'role', UserRole.appraiser)
            .having((l) => l.phone, 'phone', '0912345678')
            .having((l) => l.autoSubmit, 'autoSubmit', isFalse),
      );
    },
  );
}
