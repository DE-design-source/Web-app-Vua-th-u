import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/features/contractor/contractor_report_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_contractor_repository.dart';
import 'fake_contractor_settings_store.dart';

void main() {
  late FakeContractorRepository repo;
  late FakeContractorSettingsStore settings;
  late List<Uri> opened;
  late List<String> copied;
  late bool canOpen;

  setUp(() {
    repo = FakeContractorRepository();
    settings = FakeContractorSettingsStore();
    opened = [];
    copied = [];
    canOpen = true;
  });

  ContractorReportController make() {
    final c = ContractorReportController(
      repo,
      settings,
      projectId: 5,
      logId: 70,
      open: (uri) async {
        opened.add(uri);
        return canOpen;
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

  test('lời nhắn theo tên chủ nhà và mô tả nhật ký', () async {
    final c = make();
    await c.load();

    expect(
      c.greeting('Anh Hưng'),
      'Chào Anh Hưng, hôm nay đội thi công đã lắp cốp pha cột tầng 2, '
      'anh chị xem qua ảnh báo cáo công trình ạ, em cám ơn anh chị ạ.',
    );
    expect(c.greeting('').startsWith('Chào anh chị, '), isTrue);
  });

  test('SĐT sai thì không gửi', () async {
    final c = make();
    await c.load();

    final result = await c.send(message: 'Chào', ownerName: '', phone: '123');

    expect(result.ok, isFalse);
    expect(result.message, startsWith('SĐT chưa đúng'));
    expect(copied, isEmpty);
  });

  test('có SĐT: lưu chủ nhà, chép lời nhắn + link, mở chat Zalo', () async {
    final c = make();
    await c.load();

    final result = await c.send(
      message: 'Chào anh',
      ownerName: 'Anh Hưng',
      phone: '0912 345 678',
    );

    expect(result.ok, isTrue);
    expect(copied, ['Chào anh\nhttp://test/bc/70-abc']);
    expect(opened.single.toString(), 'https://zalo.me/0912345678');
    expect(settings.owners[5]?.phone, '0912345678');
    expect(c.sent, isTrue);
  });

  test('không mở được Zalo vẫn chép và báo gửi cho SĐT', () async {
    canOpen = false;
    final c = make();
    await c.load();

    final result = await c.send(
      message: 'Chào',
      ownerName: '',
      phone: '0912345678',
    );

    expect(
      result.message,
      'Không mở được Zalo. Lời nhắn và link đã chép, mở Zalo và gửi cho 0912 345 678.',
    );
    expect(c.sent, isFalse);
  });

  test('chủ nhà đã lưu được đọc lại, chép link và mở trình duyệt', () async {
    settings.owners[5] = const OwnerContact(
      name: 'Chị Lan',
      phone: '0905000111',
    );
    final c = make();
    await c.load();

    expect(c.owner.name, 'Chị Lan');
    expect(await c.copyLink(), 'Đã chép link báo cáo.');
    expect(copied, ['http://test/bc/70-abc']);
    expect(await c.openInBrowser(), isTrue);
    expect(opened.single.toString(), 'http://test/bc/70-abc');
  });
}
