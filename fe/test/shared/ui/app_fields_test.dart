import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('chữ đầu ô (+84) luôn hiện kể cả khi ô trống, chưa chạm', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AppTextField(
            label: 'Số điện thoại',
            controller: controller,
            prefix: '+84 ',
            placeholder: '912 345 678',
          ),
        ),
      ),
    );
    expect(find.text('+84'), findsOneWidget);
    expect(find.text('912 345 678'), findsOneWidget);
  });
}
