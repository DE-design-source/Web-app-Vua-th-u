import 'dart:async';

import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/widgets/sign_in_required_sheet.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<List<bool?>> _open(WidgetTester tester) async {
  final results = <bool?>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => unawaited(
              showAppBottomSheet<bool>(
                context,
                builder: (_) => const SignInRequiredSheet(),
              ).then(results.add),
            ),
            child: const Text('Gửi'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Gửi'));
  await tester.pumpAndSettle();
  return results;
}

void main() {
  testWidgets('mời đăng nhập: Đăng nhập trả true', (tester) async {
    final results = await _open(tester);
    expect(
      find.text('Bạn phải đăng nhập để thực hiện tính năng này'),
      findsOneWidget,
    );
    expect(find.text('Tạo tài khoản'), findsOneWidget);
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(results, [true]);
  });

  testWidgets('Để sau: trả false', (tester) async {
    final results = await _open(tester);
    await tester.ensureVisible(find.text('Để sau'));
    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    expect(results, [false]);
  });
}
