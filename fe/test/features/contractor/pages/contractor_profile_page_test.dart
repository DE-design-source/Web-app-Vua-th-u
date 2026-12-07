import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/pages/contractor_profile_page.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_contractor_repository.dart';
import '../fake_contractor_settings_store.dart';
import 'home_harness.dart';

/// Mở trang hồ sơ từ một trang có nút "Mở", để thử quay lại.
Future<FakeContractorRepository> _open(
  WidgetTester tester, {
  ApiException? error,
}) async {
  final repo = FakeContractorRepository()..nextError = error;
  await pumpHomePage(
    tester,
    Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ContractorProfilePage(
                  repo: repo,
                  settings: FakeContractorSettingsStore(),
                ),
              ),
            ),
            child: const Text('Mở'),
          ),
        ),
      ),
    ),
    pushed: [],
  );
  await tester.tap(find.text('Mở'));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('điền sẵn hồ sơ công ty và chuyên môn đã chọn', (tester) async {
    await _open(tester);

    expect(find.text('Hồ sơ công ty'), findsOneWidget);
    expect(find.text('Công ty TNHH Xây dựng Hùng Phát'), findsOneWidget);
    expect(find.text('Đà Nẵng'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Nhận làm'), findsOneWidget);
    final chip = tester.widget<AppFilterChip>(
      find.widgetWithText(AppFilterChip, 'Biệt thự'),
    );
    expect(chip.selected, isTrue);
    expect(find.text('Lưu hồ sơ công ty'), findsOneWidget);
  });

  testWidgets('sửa rồi lưu thì gửi và quay lại', (tester) async {
    final repo = await _open(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Công ty TNHH Xây dựng Hùng Phát'),
      'Hùng Phát Group',
    );
    await tester.tap(find.text('Nội thất'));
    await tester.pump();
    await tester.tap(find.text('Lưu hồ sơ công ty'));
    await tester.pumpAndSettle();

    expect(repo.calls.last, 'saveProfile Hùng Phát Group');
    expect(find.text('Đã lưu hồ sơ công ty.'), findsOneWidget);
    expect(find.text('Mở'), findsOneWidget);
  });

  testWidgets('lưu lỗi hiện câu báo trên trang', (tester) async {
    final repo = await _open(tester);
    repo.nextError = const ApiException('Tên công ty quá dài');

    await tester.tap(find.text('Lưu hồ sơ công ty'));
    await tester.pumpAndSettle();

    expect(find.text('Tên công ty quá dài'), findsOneWidget);
  });

  testWidgets('thoát khi chưa lưu phải hỏi lại', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Sửa chữa'));
    await tester.pump();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.text('Bỏ thay đổi?'), findsOneWidget);

    await tester.tap(find.text('Bỏ thay đổi'));
    await tester.pumpAndSettle();
    expect(find.text('Mở'), findsOneWidget);
  });

  testWidgets('tải lỗi có nút thử lại', (tester) async {
    await _open(tester, error: const ApiException('Mất mạng'));

    expect(find.text('Mất mạng'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Lưu hồ sơ công ty'), findsOneWidget);
  });
}
