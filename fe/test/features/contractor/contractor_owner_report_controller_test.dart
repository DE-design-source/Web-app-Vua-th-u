import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_owner_report_controller.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contractor_json.dart';
import 'fake_contractor_repository.dart';

void main() {
  late FakeContractorRepository repo;

  setUp(() => repo = FakeContractorRepository());

  ContractorOwnerReportController make(String project) {
    final c = ContractorOwnerReportController(
      repo,
      portfolio: '/nt/9-abc',
      project: project,
    );
    addTearDown(c.dispose);
    return c;
  }

  test('lấy link báo cáo của dự án trùng tên rồi tải báo cáo', () async {
    final c = make('Nhà phố anh Hưng');
    await c.load();
    expect(repo.calls, ['publicPortfolio /nt/9-abc', 'publicReport 70-abc']);
    expect(c.report?.company, 'Hùng Phát');
    expect(c.error, isEmpty);
  });

  test('không có dự án trùng tên thì lấy dự án đầu có báo cáo', () async {
    repo.portfolioData = const [
      NtPortfolioProject(name: 'Chưa có nhật ký', report: ''),
      NtPortfolioProject(name: 'Dự án khác', report: '/bc/1-old'),
    ];
    await make('Không có').load();
    expect(repo.calls.last, 'publicReport 1-old');
  });

  test('chưa có nhật ký nào thì báo lỗi', () async {
    repo.portfolioData = const [NtPortfolioProject(name: 'A', report: '')];
    final c = make('A');
    await c.load();
    expect(c.report, isNull);
    expect(c.error, 'Nhà thầu chưa có nhật ký thi công để xem.');
  });

  test('lỗi mạng hiện câu báo', () async {
    repo.nextError = const ApiException('Mất mạng.');
    final c = make('A');
    await c.load();
    expect(c.error, 'Mất mạng.');
    expect(c.isLoading, isFalse);
  });

  test('hạng mục theo mô tả, không có thì loại công trình', () async {
    final c = make('Nhà phố anh Hưng');
    await c.load();
    expect(c.stage, 'Nhà phố');
    repo.reportData = NtPublicReport.fromJson({
      ...ntPublicReportJson(),
      'note': 'Cốt thép, Đổ bê tông. Đổ sàn tầng 2',
    });
    await c.load();
    expect(c.stage, 'Cốt thép');
  });
}
