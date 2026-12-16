import 'dart:typed_data';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_list_controller.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

const _fields = DossierFields(
  address: 'a',
  contractorName: '',
  contractorPhone: '',
  floors: 3,
  stage: '',
  kind: 'nha_pho',
);

CaptureController _capture(
  FakeDossierRepository repository, {
  int maxPhotos = 20,
  int? dossierId,
  LocationService location = const FakeLocationService(),
}) => CaptureController(
  repository: repository,
  location: location,
  maxPhotos: maxPhotos,
  minPhotos: 5,
  maxVideos: 5,
  dossierId: dossierId,
);

List<ShotModel> _shots(int count) => [
  for (var i = 0; i < count; i++)
    ShotModel(name: '$i.jpg', bytes: Uint8List.fromList([i])),
];

void main() {
  group('danh sách', () {
    test('tải rồi đổi tab', () async {
      final repository = FakeDossierRepository();
      final controller = DossierListController(repository);
      await controller.load();
      expect(controller.items.single.status, 'draft');
      expect(controller.items.single.code, 'HS-00012');
      expect(controller.summary?.tabs.last.key, 'todo');
      await controller.selectTab('todo');
      expect(repository.calls, ['home ', 'home todo']);
    });

    test('lỗi rồi thử lại', () async {
      final repository = FakeDossierRepository()
        ..nextError = const ApiException.network();
      final controller = DossierListController(repository);
      await controller.load();
      expect(controller.error, isNotEmpty);
      expect(controller.loading, isFalse);
      await controller.load();
      expect(controller.error, isEmpty);
      expect(controller.items, isNotEmpty);
    });
  });

  group('chi tiết', () {
    test('gửi duyệt thành công', () async {
      final controller = DossierDetailController(FakeDossierRepository(), 12);
      await controller.load();
      expect(await controller.submit(_fields), isTrue);
      expect(controller.detail?.editable, isFalse);
      expect(controller.changed, isTrue);
    });

    test('chưa đủ điều kiện gửi: giữ hồ sơ, báo lý do', () async {
      final repository = FakeDossierRepository();
      final controller = DossierDetailController(repository, 12);
      await controller.load();
      repository.nextError = const ApiException(
        'Chưa gửi được: thiếu tên nhà thầu.',
        code: 'not_submitted',
      );
      expect(await controller.submit(_fields), isFalse);
      expect(controller.error, 'Chưa gửi được: thiếu tên nhà thầu.');
      expect(controller.detail?.editable, isTrue);
      expect(controller.busy, isEmpty);
    });

    test('thiếu loại công trình và số tầng: chặn, không gọi máy chủ', () async {
      final repository = FakeDossierRepository();
      final controller = DossierDetailController(repository, 12);
      await controller.load();
      const missing = DossierFields(
        address: 'a',
        contractorName: '',
        contractorPhone: '',
        floors: 0,
        stage: '',
      );
      expect(await controller.submit(missing), isFalse);
      expect(repository.calls, isNot(contains('submit')));
      expect(
        controller.error,
        'Chọn loại công trình và số tầng trước khi gửi duyệt.',
      );
      expect(controller.fieldErrors.keys, {'kind', 'floors'});

      expect(await controller.save(missing), isTrue);
      expect(repository.calls, contains('save'));
      expect(controller.error, isEmpty);
    });

    test('lưu / gửi kèm bản đã tải để chỉ gửi ô đã đổi', () async {
      final repository = FakeDossierRepository();
      final controller = DossierDetailController(repository, 12);
      await controller.load();
      final loaded = controller.detail?.fields;
      expect(loaded, isNotNull);
      await controller.save(loaded!);
      expect(repository.sentBase, loaded);
    });

    test('chỉ thiếu một ô: câu báo nêu đúng ô đó', () {
      const base = DossierFields(
        address: '',
        contractorName: '',
        contractorPhone: '',
        floors: 2,
        stage: '',
      );
      expect(
        submitGapMessage(base.submitGaps),
        'Chọn loại công trình trước khi gửi duyệt.',
      );
      const noFloors = DossierFields(
        address: '',
        contractorName: '',
        contractorPhone: '',
        floors: null,
        stage: '',
        kind: 'khac',
      );
      expect(noFloors.submitGaps.keys, ['floors']);
      expect(
        submitGapMessage(noFloors.submitGaps),
        'Nhập số tầng trước khi gửi duyệt.',
      );
      expect(_fields.submitGaps, isEmpty);
    });
  });

  group('AI đọc ảnh', () {
    Map<String, Object?> Function() reading(
      void Function(int reads) onRead, {
      int doneAt = 3,
    }) {
      var reads = 0;
      return () {
        onRead(++reads);
        final json = detailJson();
        final house = {...json['house']! as Map<String, Object?>};
        if (reads < doneAt) {
          house['ai_state'] = 'dang_doc';
        } else {
          house['contractor_name'] = 'CÔNG TY A';
        }
        return {...json, 'house': house};
      };
    }

    test('AI đang đọc thì tự hỏi lại tới khi xong', () async {
      var reads = 0;
      final repository = FakeDossierRepository()
        ..detailData = reading((n) => reads = n);
      final controller = DossierDetailController(
        repository,
        12,
        aiPollEvery: const Duration(milliseconds: 1),
      );
      DossierDetailModel? before;
      DossierDetailModel? after;
      controller.onAiDone = (b, a) {
        before = b;
        after = a;
      };
      await controller.load();
      expect(controller.detail?.dossier.aiReading, isTrue);
      for (var i = 0; i < 100 && after == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(before?.fields.contractorName, '');
      expect(after?.fields.contractorName, 'CÔNG TY A');
      expect(controller.detail?.dossier.aiReading, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(reads, 3);
      controller.dispose();
    });

    test('đóng trang thì thôi hỏi', () async {
      var reads = 0;
      final repository = FakeDossierRepository()
        ..detailData = reading((n) => reads = n, doneAt: 1000);
      final controller = DossierDetailController(
        repository,
        12,
        aiPollEvery: const Duration(milliseconds: 1),
      );
      await controller.load();
      controller.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(reads, 1);
    });
  });

  group('chụp', () {
    test('chia lô: lô đầu tạo hồ sơ, lô sau thêm ảnh', () async {
      final repository = FakeDossierRepository();
      final controller = _capture(repository)..addPicked(_shots(6));
      expect(await controller.upload(), isTrue);
      expect(repository.calls, ['create 4', 'add 2']);
      expect(controller.dossierId, 12);
      expect(controller.messages, ['trùng']);
      expect(controller.shots, isEmpty);
    });

    test('mất mạng giữa chừng: giữ ảnh chưa tải để thử lại', () async {
      final repository = FakeDossierRepository();
      final controller = _capture(repository, dossierId: 12)
        ..addPicked(_shots(5));
      repository.nextError = const ApiException.network();
      expect(await controller.upload(), isFalse);
      expect(controller.shots.length, 5);
      expect(controller.error, isNotEmpty);
      expect(await controller.upload(), isTrue);
      expect(controller.shots, isEmpty);
    });

    test('không ảnh nào được nhận', () async {
      final repository = FakeDossierRepository()..rejectAll = true;
      final controller = _capture(repository)..addPicked(_shots(1));
      expect(await controller.upload(), isFalse);
      expect(controller.error, contains('ảnh hỏng'));
    });

    test('gắn vị trí vào ảnh chụp và chặn quá số ảnh', () async {
      final controller = _capture(FakeDossierRepository(), maxPhotos: 2);
      await controller.locate();
      controller
        ..addShot('a.jpg', Uint8List(1), DateTime.utc(2026, 12))
        ..addPicked(_shots(5));
      expect(controller.shots.length, 2);
      expect(controller.full, isTrue);
      expect(controller.address, '12 Lê Lợi, Hải Châu, Đà Nẵng');
      expect(controller.shots.first.metaJson(), {
        't': '2026-12-01 07:00',
        'lat': 16.05,
        'lng': 108.2,
        'addr': '12 Lê Lợi, Hải Châu, Đà Nẵng',
      });
      expect(controller.shots.last.metaJson(), isEmpty);
    });

    test('từ chối vị trí vẫn chụp được nhưng không có toạ độ', () async {
      final controller = _capture(
        FakeDossierRepository(),
        location: const FakeLocationService(
          LocationResult.failed(LocationProblem.denied),
        ),
      );
      await controller.locate();
      controller.addShot('a.jpg', Uint8List(1), DateTime.utc(2026, 12));
      expect(controller.location?.message, isNotEmpty);
      expect(controller.shots.single.metaJson().containsKey('lat'), isFalse);
    });
  });
}
