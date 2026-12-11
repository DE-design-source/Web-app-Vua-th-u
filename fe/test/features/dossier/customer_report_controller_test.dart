import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/storage/dossier_owner_store.dart';
import 'package:buildmap/features/dossier/customer_report_controller.dart';
import 'package:buildmap/features/dossier/customer_report_zalo.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/widgets/dossier_update_message.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

class _MemoryOwners implements DossierOwnerStore {
  final Map<int, OwnerContact> saved = {};

  @override
  Future<OwnerContact> read(int dossierId) async =>
      saved[dossierId] ?? OwnerContact.empty;

  @override
  Future<bool> write(int dossierId, OwnerContact owner) async {
    saved[dossierId] = owner;
    return true;
  }
}

({CustomerReportController controller, List<String> copied, List<Uri> opened})
_make({_MemoryOwners? owners, bool opens = true}) {
  final copied = <String>[];
  final opened = <Uri>[];
  final controller = CustomerReportController(
    dossierId: 12,
    load: () async => DossierDetailModel.fromJson(detailJson()),
    owners: owners ?? _MemoryOwners(),
    open: (uri) async {
      opened.add(uri);
      return opens;
    },
    copy: (text) async => copied.add(text),
    now: () => DateTime(2026, 12, 11, 9),
  );
  addTearDown(controller.dispose);
  return (controller: controller, copied: copied, opened: opened);
}

void main() {
  test('lời nhắn soạn sẵn: chào theo tên, ngày, công trình, giai đoạn', () {
    expect(
      customerReportMessage(
        name: ' Chị Tuyết ',
        address: '12 Lê Lợi',
        stage: 'Xây phần thô',
        day: DateTime(2026, 12, 1),
      ),
      'Chào Chị Tuyết, em là cộng tác viên Vua Thầu. Hôm nay (01/12) '
      'em đã chụp cập nhật công trình 12 Lê Lợi, giai đoạn xây phần thô ạ.',
    );
    expect(
      customerReportMessage(
        name: '',
        address: '',
        stage: '',
        day: DateTime(2026, 3, 9),
      ),
      'Chào anh/chị, em là cộng tác viên Vua Thầu. Hôm nay (09/03) '
      'em đã chụp cập nhật công trình nhà mình ạ.',
    );
  });

  test('SĐT Zalo: nhận nhiều cách viết, chuẩn về 0xxxxxxxxx', () {
    expect(zaloPhone('+84 912.345.678'), '0912345678');
    expect(zaloPhone('0912 345 678'), '0912345678');
    expect(zaloPhone('0212345678'), isNull);
    expect(prettyPhone('0912345678'), '0912 345 678');
  });

  test('đọc chủ nhà đã lưu và hồ sơ, soạn lời nhắn theo địa chỉ', () async {
    final owners = _MemoryOwners()
      ..saved[12] = const OwnerContact(name: 'Chị Tuyết', phone: '0912345678');
    final r = _make(owners: owners);
    await r.controller.load();
    await pumpEventQueue();
    expect(r.controller.ownerLoaded, isTrue);
    expect(r.controller.owner.phone, '0912345678');
    expect(r.controller.address, '12 Lê Lợi, Đà Nẵng');
    expect(r.controller.message('Chị Tuyết'), contains('Hôm nay (11/12)'));
  });

  test('gửi: SĐT trống hoặc sai thì báo dưới ô, không chép', () async {
    final r = _make();
    final empty = await r.controller.send(
      message: 'Chào',
      ownerName: '',
      phone: ' ',
    );
    expect(empty.phoneError, 'Nhập SĐT Zalo của chủ nhà.');
    final wrong = await r.controller.send(
      message: 'Chào',
      ownerName: '',
      phone: '12345',
    );
    expect(
      wrong.phoneError,
      'SĐT chưa đúng: số di động 10 số, bắt đầu bằng 0.',
    );
    final blank = await r.controller.send(
      message: ' ',
      ownerName: '',
      phone: '0912345678',
    );
    expect(blank.notice, 'Lời nhắn đang trống.');
    expect(r.copied, isEmpty);
  });

  test('gửi: lưu chủ nhà, chép lời nhắn, mở chat Zalo theo SĐT', () async {
    final owners = _MemoryOwners();
    final r = _make(owners: owners);
    final result = await r.controller.send(
      message: ' Chào chị ',
      ownerName: 'Chị Tuyết',
      phone: '+84 912 345 678',
    );
    expect(r.copied, ['Chào chị']);
    expect(r.opened.single.toString(), 'https://zalo.me/0912345678');
    expect(owners.saved[12]?.phone, '0912345678');
    expect(r.controller.sent, isTrue);
    expect(
      result.notice,
      'Đã chép lời nhắn. Trong Zalo, chạm giữ ô nhập tin, chọn Dán rồi gửi.',
    );
  });

  test('không mở được Zalo: vẫn chép, hướng dẫn gửi tay', () async {
    final r = _make(opens: false);
    final result = await r.controller.send(
      message: 'Chào',
      ownerName: '',
      phone: '0912345678',
    );
    expect(r.copied, ['Chào']);
    expect(r.controller.sent, isFalse);
    expect(
      result.notice,
      'Không mở được Zalo. Lời nhắn đã chép, mở Zalo và gửi cho 0912 345 678.',
    );
  });
}
