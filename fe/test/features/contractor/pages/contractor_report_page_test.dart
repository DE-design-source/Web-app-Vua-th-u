import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_report_page.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import 'home_harness.dart';

Finder _message() => find.descendant(
  of: find.widgetWithText(AppTextField, 'Lời nhắn (Không bắt buộc)'),
  matching: find.byType(TextField),
);

class _Harness {
  final FakeContractorRepository repo = FakeContractorRepository();
  final List<String> shared = [];
  final List<String> copied = [];
  bool canShare = true;

  Future<void> open(WidgetTester tester) => pumpHomePage(
    tester,
    ContractorReportPage(
      repo: repo,
      projectId: 5,
      logId: 70,
      share: (text, {origin}) async {
        shared.add(text);
        return canShare;
      },
      copy: (text) async => copied.add(text),
      // 18:00 ngày 04/12/2026, cùng ngày với nhật ký mẫu.
      clock: () => DateTime.utc(2026, 12, 4, 11),
    ),
    pushed: [],
  );
}

void main() {
  testWidgets(
    'mẫu 30/12/2026: địa chỉ, mọi ảnh, lời nhắn soạn sẵn, Chia sẻ / Xong',
    (tester) async {
      final h = _Harness();
      h.repo.reportData = NtPublicReport.fromJson({
        ...ntPublicReportJson(),
        'photos': [
          for (var i = 1; i <= 5; i++) '/api/v1/public/bc/70-abc/photos/$i',
        ],
      });
      await h.open(tester);

      expect(h.repo.calls, ['logReport 5 70', 'publicReport 70-abc']);
      expect(find.text('Báo cáo cho khách hàng'), findsOneWidget);
      expect(find.text(h.repo.reportData.address), findsOneWidget);
      expect(find.byType(AppPhoto), findsNWidgets(5));
      expect(
        tester.widget<TextField>(_message()).controller?.text,
        startsWith('Chào anh chị, hôm nay đội thi công'),
      );
      expect(find.text('Chia sẻ'), findsOneWidget);
      expect(find.text('Xong'), findsOneWidget);
      expect(find.text('Gửi khách hàng'), findsNothing);
      expect(find.text('Tên chủ nhà'), findsNothing);
      expect(find.text('SĐT Zalo của chủ nhà'), findsNothing);
    },
  );

  testWidgets('bấm Chia sẻ: mở bảng chia sẻ với lời nhắn đã sửa + link', (
    tester,
  ) async {
    final h = _Harness();
    await h.open(tester);

    await tester.enterText(_message(), 'Chào chị Lan');
    await tester.tap(find.text('Chia sẻ'));
    await tester.pumpAndSettle();

    expect(h.shared, ['Chào chị Lan\nhttp://test/bc/70-abc']);
    expect(h.copied, isEmpty);
  });

  testWidgets('không mở được bảng chia sẻ: chép và báo dán vào Zalo', (
    tester,
  ) async {
    final h = _Harness()..canShare = false;
    await h.open(tester);

    await tester.tap(find.text('Chia sẻ'));
    await tester.pumpAndSettle();

    expect(h.copied.single, endsWith('\nhttp://test/bc/70-abc'));
    expect(find.textContaining('Chưa mở được bảng chia sẻ'), findsOneWidget);
  });

  testWidgets('tải lỗi có nút thử lại', (tester) async {
    final h = _Harness();
    h.repo.nextError = const ApiException('Không tìm thấy nhật ký');
    await h.open(tester);

    expect(find.text('Không tìm thấy nhật ký'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Chia sẻ'), findsOneWidget);
  });
}
