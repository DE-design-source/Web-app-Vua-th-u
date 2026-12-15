import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_report_page.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import '../fake_contractor_settings_store.dart';
import 'home_harness.dart';

Finder _field(String label) => find.descendant(
  of: find.widgetWithText(AppTextField, label),
  matching: find.byType(TextField),
);

class _Harness {
  final FakeContractorRepository repo = FakeContractorRepository();
  final FakeContractorSettingsStore settings = FakeContractorSettingsStore();
  final List<Uri> opened = [];
  final List<String> copied = [];
  bool canOpen = true;

  Future<void> open(WidgetTester tester, {int uploaded = 0}) => pumpHomePage(
    tester,
    ContractorReportPage(
      repo: repo,
      projectId: 5,
      logId: 70,
      uploaded: uploaded,
      settings: settings,
      open: (uri) async {
        opened.add(uri);
        return canOpen;
      },
      copy: (text) async => copied.add(text),
      // 18:00 ngày 04/12/2026, cùng ngày với nhật ký mẫu.
      clock: () => DateTime.utc(2026, 12, 4, 11),
    ),
    pushed: [],
  );
}

void main() {
  testWidgets('xem trước báo cáo, lời nhắn soạn sẵn', (tester) async {
    final h = _Harness();
    await h.open(tester, uploaded: 3);

    expect(h.repo.calls, ['logReport 5 70', 'publicReport 70-abc']);
    expect(find.text('Báo cáo cho khách hàng'), findsOneWidget);
    expect(
      find.text(
        'Đã tải lên 3 ảnh/video. Gửi link cho chủ nhà xem tiến độ hôm nay.',
      ),
      findsOneWidget,
    );
    expect(find.text('HÙNG PHÁT · NHẬT KÝ THI CÔNG'), findsOneWidget);
    expect(find.text('Nhà phố Hải Châu · 04/12'), findsOneWidget);
    expect(find.text('1 ảnh · 1 video'), findsOneWidget);
    expect(find.text('Xác minh GPS & giờ chụp'), findsOneWidget);
    expect(find.text('test/bc/70-abc'), findsOneWidget);
    expect(find.text('Tên chủ nhà'), findsOneWidget);
    expect(
      find.textContaining('Chào anh chị, hôm nay đội thi công'),
      findsOneWidget,
    );
    expect(find.text('Gửi khách hàng'), findsOneWidget);
    expect(find.text('Bỏ qua'), findsOneWidget);
  });

  testWidgets('chép link và mở trình duyệt', (tester) async {
    final h = _Harness();
    await h.open(tester);

    await tester.tap(find.byTooltip('Chép link báo cáo'));
    await tester.pumpAndSettle();
    expect(h.copied, ['http://test/bc/70-abc']);
    expect(find.text('Đã chép link báo cáo.'), findsOneWidget);

    await tester.tap(find.text('Xem'));
    await tester.pumpAndSettle();
    expect(h.opened.single.toString(), 'http://test/bc/70-abc');
  });

  testWidgets('nhập tên + SĐT rồi gửi qua Zalo, thẻ chủ nhà hiện ra', (
    tester,
  ) async {
    final h = _Harness();
    await h.open(tester);

    await tester.enterText(_field('Tên chủ nhà'), 'Anh Hưng');
    await tester.pump();
    expect(find.textContaining('Chào Anh Hưng, hôm nay'), findsOneWidget);
    await tester.enterText(_field('SĐT Zalo của chủ nhà'), '0912 345 678');
    await tester.tap(find.text('Gửi khách hàng'));
    await tester.pumpAndSettle();

    expect(h.copied.single, endsWith('\nhttp://test/bc/70-abc'));
    expect(h.opened.single.toString(), 'https://zalo.me/0912345678');
    expect(h.settings.owners[5]?.name, 'Anh Hưng');
    expect(find.text('Anh Hưng · Chủ nhà'), findsOneWidget);
    expect(find.text('Zalo 0912 345 678'), findsOneWidget);
    expect(find.text('Xong'), findsOneWidget);
  });

  testWidgets('SĐT sai báo dưới ô nhập', (tester) async {
    final h = _Harness();
    await h.open(tester);

    await tester.enterText(_field('SĐT Zalo của chủ nhà'), '123');
    await tester.tap(find.text('Gửi khách hàng'));
    await tester.pumpAndSettle();

    expect(find.textContaining('số di động 10 số'), findsOneWidget);
    expect(find.text('SĐT chưa đúng, kiểm tra lại ô báo đỏ.'), findsOneWidget);
    expect(h.copied, isEmpty);
  });

  testWidgets('chủ nhà đã lưu hiện thẻ, bấm Đổi để sửa', (tester) async {
    final h = _Harness();
    h.settings.owners[5] = const OwnerContact(
      name: 'Chị Lan',
      phone: '0905000111',
    );
    await h.open(tester);

    expect(find.text('Chị Lan · Chủ nhà'), findsOneWidget);
    expect(find.textContaining('Chào Chị Lan, hôm nay'), findsOneWidget);
    await tester.tap(find.text('Đổi'));
    await tester.pumpAndSettle();
    expect(find.text('SĐT Zalo của chủ nhà'), findsOneWidget);
  });

  testWidgets('tải lỗi có nút thử lại', (tester) async {
    final h = _Harness();
    h.repo.nextError = const ApiException('Không tìm thấy nhật ký');
    await h.open(tester);

    expect(find.text('Không tìm thấy nhật ký'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('GỬI CHO'), findsOneWidget);
    expect(find.byType(ContractorReportPage), findsOneWidget);
  });

  testWidgets('nhiều ảnh: 4 ảnh nhỏ, ảnh thứ 4 phủ +N', (tester) async {
    final h = _Harness();
    h.repo.reportData = NtPublicReport.fromJson({
      ...ntPublicReportJson(),
      'photos': [
        for (var i = 1; i <= 7; i++) '/api/v1/public/bc/70-abc/photos/$i',
      ],
    });
    await h.open(tester);

    expect(find.text('7 ảnh · 1 video'), findsOneWidget);
    expect(find.text('+2'), findsOneWidget);
    expect(find.text('LỜI NHẮN'), findsOneWidget);
    expect(find.text('XEM TRƯỚC BÁO CÁO'), findsOneWidget);
  });

  testWidgets('gửi Zalo được thì báo đã chép; SĐT sai thì báo kiểm tra', (
    tester,
  ) async {
    final h = _Harness();
    await h.open(tester);

    await tester.enterText(_field('SĐT Zalo của chủ nhà'), '123');
    await tester.tap(find.text('Gửi khách hàng'));
    await tester.pumpAndSettle();
    expect(find.text('SĐT chưa đúng, kiểm tra lại ô báo đỏ.'), findsOneWidget);

    await tester.enterText(_field('SĐT Zalo của chủ nhà'), '0912345678');
    await tester.tap(find.text('Gửi khách hàng'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Trong Zalo, chạm giữ ô nhập tin'),
      findsOneWidget,
    );
  });

  testWidgets('không mở được Zalo, trình duyệt thì báo lỗi', (tester) async {
    final h = _Harness()..canOpen = false;
    await h.open(tester);

    await tester.tap(find.text('Gửi khách hàng'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mở Zalo / Messenger, dán'), findsOneWidget);

    await tester.tap(find.text('Xem'));
    await tester.pumpAndSettle();
    expect(find.text('Không mở được trình duyệt.'), findsOneWidget);
  });
}
