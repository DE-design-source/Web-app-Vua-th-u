import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_capture_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';
import 'contractor_json.dart';
import 'fake_contractor_repository.dart';
import 'fake_contractor_settings_store.dart';
import 'fake_gallery_saver.dart';

/// Vị trí đổi được giữa các lần hỏi (ở nhà, rồi ra công trường).
class _MovingLocation extends FakeLocationService {
  double lat = 16.05;

  @override
  Future<LocationResult> current() async =>
      LocationResult.ok(DevicePosition(lat: lat, lng: 108.2, accuracy: 6));

  @override
  Future<DevicePosition?> currentIfGranted() async =>
      (await current()).position;
}

void main() {
  late FakeContractorRepository repo;
  late FakeContractorSettingsStore settings;
  late _MovingLocation location;
  late ContractorCaptureController c;

  setUp(() {
    repo = FakeContractorRepository();
    settings = FakeContractorSettingsStore();
    location = _MovingLocation();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    void Function(BuildContext context)? onAccount,
    Future<bool> Function(BuildContext context)? ensureSignedIn,
  }) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    c = ContractorCaptureController(
      repository: repo,
      location: location,
      settings: settings,
      gallery: FakeGallerySaver(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ContractorCapturePage(
          repo: repo,
          location: location,
          controller: c,
          onAccount: onAccount,
          ensureSignedIn: ensureSignedIn,
        ),
        onGenerateRoute: (settings) => MaterialPageRoute<Object?>(
          builder: (_) => Text('Trang ${settings.name}'),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('mở lại app ở chỗ khác: lấy lại vị trí, không in chỗ cũ', (
    tester,
  ) async {
    await open(tester);
    expect(c.position?.lat, 16.05);
    location.lat = 16.2;
    repo.address = 'Công trường Hoà Vang';
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await settle(tester);
    expect(c.position?.lat, 16.2);
    expect(c.address, 'Công trường Hoà Vang');
  });

  testWidgets('đổi thương hiệu, lưới ở Tài khoản rồi quay lại: dùng ngay', (
    tester,
  ) async {
    await open(
      tester,
      onAccount: (context) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const Text('Tài khoản giả')),
      ),
    );
    expect(c.brand, 'Hùng Phát');
    await tester.tap(find.byTooltip('Tài khoản và cài đặt'));
    await settle(tester);
    repo.homeData = NtHome.fromJson({
      ...ntHomeJson(),
      'profile': {...ntProfileJson(), 'brand': 'Tên Mới'},
    });
    settings.grid = true;
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await settle(tester);
    expect(c.brand, 'Tên Mới');
    expect(c.grid, isTrue);
  });

  testWidgets('mạng chậm, bấm Tải lên hai lần: chỉ một bảng chọn dự án', (
    tester,
  ) async {
    await open(tester);
    c.addShot('a.jpg', Uint8List.fromList([1]), DateTime.utc(2026, 12, 5));
    await tester.pump();
    await tester.tap(find.textContaining('Xong'));
    await tester.pumpAndSettle();
    final gate = Completer<void>();
    repo.gate = gate.future;
    final button = find.textContaining('Tải lên');
    await tester.tap(button);
    await tester.pump();
    await tester.tap(button, warnIfMissed: false);
    await tester.pump();
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Nhật ký này của dự án nào?'), findsOneWidget);
    expect(repo.calls.where((x) => x == 'projects'), hasLength(1));
  });

  testWidgets('hết phiên: chưa đăng nhập lại thì không gửi, ảnh còn nguyên', (
    tester,
  ) async {
    var signedIn = false;
    await open(tester, ensureSignedIn: (_) async => signedIn);
    c
      ..selectProject(repo.projectsData.single)
      ..addShot('a.jpg', Uint8List.fromList([1]), DateTime.utc(2026, 12, 5));
    await tester.pump();
    await tester.tap(find.textContaining('Xong'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Tải lên'));
    await tester.pumpAndSettle();
    expect(repo.calls.where((x) => x.startsWith('addLog')), isEmpty);
    expect(c.shots, hasLength(1));
    signedIn = true;
    await tester.tap(find.textContaining('Tải lên'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('addLog 5 1'));
  });

  testWidgets('ảnh đã lưu, video lỗi: không cho đổi dự án, ghi chú', (
    tester,
  ) async {
    await open(tester);
    c
      ..selectProject(repo.projectsData.single)
      ..addShot('a.jpg', Uint8List.fromList([1]), DateTime.utc(2026, 12, 5))
      ..addVideo(UploadFile(name: 'v.mp4', bytes: Uint8List(3)));
    await tester.pump();
    await tester.tap(find.textContaining('Xong'));
    await tester.pumpAndSettle();
    expect(find.text('Đổi'), findsOneWidget);
    var posts = 0;
    repo.onCall = (name) {
      if (name.startsWith('addLog') && ++posts == 2) {
        throw const ApiException('Mất mạng.');
      }
    };
    await tester.tap(find.textContaining('Tải lên'));
    await tester.pumpAndSettle();
    expect(c.error, contains('còn 1 video chưa gửi'));
    expect(find.text('Đổi'), findsNothing);
    final note = tester.widget<EditableText>(find.byType(EditableText));
    expect(note.readOnly, isTrue);
    await tester.tap(find.text('Cốt thép'));
    expect(c.categories, isEmpty);
  });
}
