import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_owner_report_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import 'home_harness.dart';

Future<List<Uri>> _open(
  WidgetTester tester,
  FakeContractorRepository repo,
) async {
  final opened = <Uri>[];
  await pumpHomePage(
    tester,
    ContractorOwnerReportPage(
      repo: repo,
      portfolio: '/nt/9-abc',
      project: 'Nhà phố anh Hưng',
      open: (uri) async {
        opened.add(uri);
        return true;
      },
    ),
    pushed: [],
  );
  return opened;
}

void main() {
  testWidgets('báo cáo: đầu trang, cập nhật mới nhất, tiến độ, nhật ký trước', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);

    expect(find.text('Hùng Phát'), findsOneWidget);
    expect(find.text('Báo cáo thi công gửi quý khách hàng'), findsOneWidget);
    expect(find.text('CẬP NHẬT MỚI NHẤT'), findsOneWidget);
    expect(find.text('Nhà phố Hải Châu'), findsOneWidget);
    expect(find.text('Thứ Sáu, 04/12/2026 · 17:30'), findsOneWidget);
    expect(find.text('“Lắp cốp pha cột tầng 2”'), findsOneWidget);
    expect(find.text('Tiến độ công trình'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('Ngày 15 · 4 nhật ký · 18 ảnh'), findsOneWidget);
    expect(find.text('Nhật ký trước đây'), findsOneWidget);
    expect(find.text('03/12'), findsOneWidget);
    expect(find.text('Đổ móng'), findsOneWidget);
  });

  testWidgets('Gọi nhà thầu, Nhắn Zalo mở link ngoài', (tester) async {
    final opened = await _open(tester, FakeContractorRepository());

    await tester.tap(find.text('Gọi nhà thầu'));
    await tester.tap(find.text('Nhắn Zalo'));
    await tester.pump();

    expect(opened.map((u) => u.toString()), [
      'tel:0905000111',
      'https://zalo.me/0905000111',
    ]);
  });

  testWidgets('lưới ảnh: 2 lớn + 3 nhỏ, ô cuối "+N ảnh"', (tester) async {
    final repo = FakeContractorRepository()
      ..reportData = NtPublicReport.fromJson({
        ...ntPublicReportJson(),
        'photos': [for (var i = 0; i < 7; i++) '/p/$i'],
      });
    await _open(tester, repo);

    expect(find.text('+2 ảnh'), findsOneWidget);
  });

  testWidgets('lỗi thì hiện câu báo và Thử lại', (tester) async {
    final repo = FakeContractorRepository()
      ..nextError = const ApiException('Mất mạng.');
    await _open(tester, repo);

    expect(find.text('Mất mạng.'), findsOneWidget);
    expect(find.text('Báo cáo thi công gửi quý khách hàng'), findsOneWidget);
  });
}
