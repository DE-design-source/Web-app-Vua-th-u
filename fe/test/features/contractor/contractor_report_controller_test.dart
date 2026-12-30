import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_report_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_contractor_repository.dart';

void main() {
  late FakeContractorRepository repo;
  late List<String> shared;
  late List<String> copied;
  late bool canShare;

  setUp(() {
    repo = FakeContractorRepository();
    shared = [];
    copied = [];
    canShare = true;
  });

  ContractorReportController make() {
    final c = ContractorReportController(
      repo,
      projectId: 5,
      logId: 70,
      share: (text, {origin}) async {
        shared.add(text);
        return canShare;
      },
      copy: (text) async => copied.add(text),
      // 18:00 ngày 04/12/2026, cùng ngày với nhật ký mẫu.
      clock: () => DateTime.utc(2026, 12, 4, 11),
    );
    addTearDown(c.dispose);
    return c;
  }

  test('lấy link báo cáo rồi tải nội dung xem trước', () async {
    final c = make();

    await c.load();

    expect(repo.calls, ['logReport 5 70', 'publicReport 70-abc']);
    expect(c.url, 'http://test/bc/70-abc');
    expect(c.report?.project, 'Nhà phố Hải Châu');
  });

  test('tải lỗi giữ câu báo', () async {
    repo.nextError = const ApiException('Không tìm thấy nhật ký');
    final c = make();

    await c.load();

    expect(c.report, isNull);
    expect(c.error, 'Không tìm thấy nhật ký');
  });

  test('lời nhắn soạn sẵn theo mô tả nhật ký', () async {
    final c = make();
    await c.load();

    expect(
      c.greeting(),
      'Chào anh chị, hôm nay đội thi công đã lắp cốp pha cột tầng 2, '
      'anh chị xem qua ảnh báo cáo công trình ạ, em cám ơn anh chị ạ.',
    );
  });

  test('Chia sẻ: mở bảng chia sẻ với lời nhắn + link, không chép', () async {
    final c = make();
    await c.load();

    expect(await c.share('Chào anh '), isEmpty);
    expect(shared, ['Chào anh\nhttp://test/bc/70-abc']);
    expect(copied, isEmpty);

    expect(await c.share('   '), isEmpty);
    expect(shared.last, 'http://test/bc/70-abc');
  });

  test('không mở được bảng chia sẻ: chép lời nhắn + link và báo', () async {
    canShare = false;
    final c = make();
    await c.load();

    final problem = await c.share('Chào');

    expect(problem, startsWith('Chưa mở được bảng chia sẻ'));
    expect(copied, ['Chào\nhttp://test/bc/70-abc']);
  });
}
