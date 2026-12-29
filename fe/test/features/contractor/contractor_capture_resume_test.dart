import 'dart:typed_data';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'contractor_json.dart';
import 'fake_contractor_repository.dart';
import 'fake_contractor_settings_store.dart';
import 'fake_gallery_saver.dart';

ContractorCaptureController _controller(
  PendingMediaStore store,
  FakeContractorRepository repo, {
  int? projectId,
  NtSite? site,
  FakeGallerySaver? gallery,
}) => ContractorCaptureController(
  repository: repo,
  location: const FakeLocationService(),
  settings: FakeContractorSettingsStore()..saveToDevice = true,
  gallery: gallery ?? FakeGallerySaver(),
  projectId: projectId,
  site: site,
  pendingStore: store,
);

final _at = DateTime.utc(2026, 12, 15, 2, 30);
Uint8List _bytes(int b) => Uint8List.fromList([b]);

/// Lời gọi addLog thứ [n] (đếm từ 1) bị đứt mạng.
void _failAddLog(FakeContractorRepository repo, int n) {
  var count = 0;
  repo.onCall = (name) {
    if (name.startsWith('addLog') && ++count == n) {
      throw const ApiException('Mất mạng');
    }
  };
}

void main() {
  test(
    'nhận công trình xong thì đứt mạng: mở lại từ dự án mới thấy lại ảnh',
    () async {
      final store = MemoryPendingMediaStore();
      final repo = FakeContractorRepository();
      _failAddLog(repo, 1);
      final first =
          _controller(store, repo, site: NtSite.fromJson(ntSiteJson()))
            ..addShot('a.jpg', _bytes(1), _at)
            ..addShot('b.jpg', _bytes(2), _at);
      expect(await first.upload(''), isNull);
      expect(repo.calls, ['claimSite 88', 'addLog 5 2']);
      await first.pendingIdle;
      first.dispose();
      expect(await store.counts(), {'nt-p5': 2});

      final again = _controller(store, repo, projectId: 5);
      await again.restorePending();
      expect(again.shots.map((s) => s.name), ['a.jpg', 'b.jpg']);
    },
  );

  test('chụp trước, chọn dự án sau: ảnh chờ chuyển sang nhóm dự án', () async {
    final store = MemoryPendingMediaStore();
    final c = _controller(store, FakeContractorRepository())
      ..addShot('a.jpg', _bytes(1), _at)
      ..selectProject(NtProject.fromJson(ntProjectJson(id: 7)))
      ..addShot('b.jpg', _bytes(2), _at);
    await c.pendingIdle;
    expect(await store.counts(), {'nt-p7': 2});
  });

  test('ảnh đã lưu vào máy: mở lại app chụp thêm không lưu lặp', () async {
    final store = MemoryPendingMediaStore();
    final repo = FakeContractorRepository();
    final gallery = FakeGallerySaver();
    final first = _controller(store, repo, projectId: 5, gallery: gallery);
    await first.load();
    first.addShot('a.jpg', _bytes(1), _at);
    expect(await first.saveShots(), '');
    expect(gallery.saved, hasLength(1));
    await first.pendingIdle;
    first.dispose();

    final again = _controller(store, repo, projectId: 5, gallery: gallery);
    await again.load();
    await again.restorePending();
    again.addShot('b.jpg', _bytes(2), _at);
    expect(await again.saveShots(), '');
    expect(gallery.saved.map((s) => s.bytes.single), [1, 2]);
  });
}
