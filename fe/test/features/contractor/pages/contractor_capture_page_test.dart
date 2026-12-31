import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_capture_page.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../contractor_json.dart';
import '../fake_contractor_repository.dart';
import '../fake_contractor_settings_store.dart';
import '../fake_gallery_saver.dart';

/// Đếm số lần hỏi vị trí.
class _CountingLocation extends FakeLocationService {
  _CountingLocation();

  int calls = 0;

  @override
  Future<LocationResult> current() {
    calls++;
    return super.current();
  }
}

final _created = NtProject.fromJson(
  ntProjectJson(id: 12, name: 'Biệt thự Sơn Trà'),
);

/// Mở màn chụp (máy test không có máy ảnh) đè lên trang gốc; [results] nhận giá trị trả về.
Future<ContractorCaptureController> _open(
  WidgetTester tester, {
  required FakeContractorRepository repo,
  int? projectId,
  List<Object?>? results,
  double textScale = 1,
  FakeContractorSettingsStore? settings,
  FakeGallerySaver? gallery,
  LocationService location = const FakeLocationService(),
  bool isWeb = false,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final controller = ContractorCaptureController(
    repository: repo,
    location: location,
    settings: settings ?? FakeContractorSettingsStore(),
    gallery: gallery ?? FakeGallerySaver(),
    projectId: projectId,
  );
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      theme: AppTheme.light,
      home: const Scaffold(body: SizedBox.shrink()),
      onGenerateRoute: (settings) {
        return MaterialPageRoute<Object?>(
          builder: (context) => settings.name == AppRoutes.ntProjectNew
              ? Center(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context, _created),
                    child: const Text('Form dự án'),
                  ),
                )
              : Text('Trang ${settings.name}'),
        );
      },
    ),
  );
  final route = navigator.currentState?.push(
    MaterialPageRoute<Object?>(
      builder: (_) => ContractorCapturePage(
        repo: repo,
        location: location,
        projectId: projectId,
        controller: controller,
        isWeb: isWeb,
      ),
    ),
  );
  unawaited(route?.then((value) => results?.add(value)));
  if (settle) await _settle(tester);
  return controller;
}

/// Mở máy ảnh đi qua kênh nền tảng thật, ngoài đồng hồ giả của test.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _shoot(ContractorCaptureController c, [int n = 1]) {
  for (var i = 0; i < n; i++) {
    c.addShot('$i.png', Uint8List.fromList([i]), DateTime.utc(2026, 12, 5));
  }
}

Future<void> _review(WidgetTester tester) async {
  await tester.tap(find.textContaining('Xong'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'bỏ quay video (29/12/2026): không có nút Quay video, không có Ảnh/Video',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await _open(tester, repo: FakeContractorRepository(), projectId: 5);
      expect(find.bySemanticsLabel('Chụp ảnh'), findsWidgets);
      expect(find.bySemanticsLabel('Quay video'), findsNothing);
      expect(find.bySemanticsLabel('Chế độ Video'), findsNothing);
      expect(find.text('Video'), findsNothing);
      expect(find.textContaining('quay video'), findsNothing);
      semantics.dispose();
    },
  );

  testWidgets(
    'không có máy ảnh: báo lỗi, có GPS, Xong bị khoá, Quay lại thoát',
    (tester) async {
      final results = <Object?>[];
      await _open(tester, repo: FakeContractorRepository(), results: results);
      expect(find.text('Chưa dùng được máy ảnh'), findsOneWidget);
      expect(find.text('GPS ±6m'), findsOneWidget);
      expect(find.text('0 ảnh'), findsOneWidget);
      await tester.tap(find.text('Quay lại'));
      await tester.pumpAndSettle();
      expect(results, [null]);
    },
  );

  testWidgets('máy thật: hỏi vị trí ngay, máy ảnh lỗi không mời mở lại', (
    tester,
  ) async {
    final location = _CountingLocation();
    await _open(
      tester,
      repo: FakeContractorRepository(),
      location: location,
      settle: false,
    );
    await tester.pump();
    expect(location.calls, 1);
    await _settle(tester);
    expect(find.text('Quay lại'), findsOneWidget);
    expect(find.text('Mở máy ảnh'), findsNothing);
  });

  testWidgets('web: mở máy ảnh xong mới hỏi vị trí; lỗi thì bấm Mở máy ảnh', (
    tester,
  ) async {
    final location = _CountingLocation();
    await _open(
      tester,
      repo: FakeContractorRepository(),
      location: location,
      isWeb: true,
      settle: false,
    );
    await tester.pump();
    expect(location.calls, 0);
    await _settle(tester);
    expect(location.calls, 1);
    expect(find.text('GPS ±6m'), findsOneWidget);
    expect(find.text('Chưa dùng được máy ảnh'), findsOneWidget);
    expect(find.text('Quay lại'), findsNothing);
    await tester.tap(find.text('Mở máy ảnh'));
    await tester.pump();
    expect(find.bySemanticsLabel('Đang mở máy ảnh'), findsOneWidget);
    expect(find.text('Mở máy ảnh'), findsNothing);
    await _settle(tester);
    expect(find.text('Mở máy ảnh'), findsOneWidget);
    expect(location.calls, 1);
  });

  testWidgets('chụp xong tự nhận dự án theo chỗ chụp rồi tải lên, trả true', (
    tester,
  ) async {
    final repo = FakeContractorRepository()
      ..projectsData = [
        NtProject.fromJson({...ntProjectJson(), 'lat': 16.0505, 'lng': 108.2}),
      ];
    final results = <Object?>[];
    final c = await _open(tester, repo: repo, results: results);
    _shoot(c, 2);
    await tester.pump();
    await _review(tester);
    expect(find.text('Tải ảnh lên hồ sơ năng lực?'), findsOneWidget);
    expect(find.text('Chọn dự án cho nhật ký'), findsNothing);
    expect(find.text('Dự án'), findsOneWidget);
    expect(find.text('12 Lê Lợi, Phường Hải Châu, Đà Nẵng'), findsOneWidget);
    expect(find.text('Chỉnh sửa'), findsOneWidget);
    expect(find.text('Chọn hạng mục hôm nay'), findsOneWidget);
    await tester.tap(find.text('Cốt thép'));
    await tester.enterText(find.byType(EditableText), 'Buộc thép sàn');
    await tester.tap(find.text('Tải lên ngay'));
    await tester.pumpAndSettle();
    expect(find.text('Nhật ký này của dự án nào?'), findsNothing);
    expect(repo.calls, containsAllInOrder(['projects', 'addLog 5 2']));
    expect(repo.calls.where((x) => x.startsWith('createProject')), isEmpty);
    expect(repo.logNotes.single, 'Cốt thép. Buộc thép sàn');
    expect(find.textContaining('Trang /nt/projects'), findsNothing);
    expect(results, [true]);
  });

  testWidgets('Chỉnh sửa: chọn dự án khác thay cho dự án tự nhận rồi tải lên', (
    tester,
  ) async {
    final repo = FakeContractorRepository()
      ..projectsData = [
        NtProject.fromJson({...ntProjectJson(), 'lat': 16.0505, 'lng': 108.2}),
        NtProject.fromJson(ntProjectJson(id: 6, name: 'Căn hộ Mỹ Khê')),
      ];
    final c = await _open(tester, repo: repo);
    _shoot(c);
    await tester.pump();
    await _review(tester);
    await tester.tap(find.text('Chỉnh sửa'));
    await tester.pumpAndSettle();
    expect(find.text('Nhật ký này của dự án nào?'), findsOneWidget);
    expect(find.text('Tạo dự án mới'), findsOneWidget);
    await tester.tap(find.text('Căn hộ Mỹ Khê'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tải lên ngay'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('addLog 6 1'));
    expect(repo.calls.where((x) => x.startsWith('createProject')), isEmpty);
  });

  testWidgets('dự án có sẵn: thẻ Dự án không có Chỉnh sửa, không so vị trí', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    final c = await _open(tester, repo: repo, projectId: 5);
    _shoot(c);
    await tester.pump();
    await _review(tester);
    expect(find.text('12 Lê Lợi, Phường Hải Châu, Đà Nẵng'), findsOneWidget);
    expect(find.text('Chỉnh sửa'), findsNothing);
    await tester.tap(find.text('Tải lên ngay'));
    await tester.pumpAndSettle();
    expect(repo.calls, isNot(contains('projects')));
    expect(repo.calls, contains('addLog 5 1'));
  });

  testWidgets(
    'không khớp dự án nào trong 200 m: tự tạo dự án mới rồi tải lên',
    (tester) async {
      final repo = FakeContractorRepository()
        ..uploadData = NtUploadResult.fromJson(ntUploadJson(logId: null));
      final results = <Object?>[];
      final c = await _open(tester, repo: repo, results: results);
      _shoot(c);
      await tester.pump();
      await _review(tester);
      expect(find.text('Chọn dự án cho nhật ký'), findsNothing);
      expect(find.text('Nhật ký này của dự án nào?'), findsNothing);
      await tester.tap(find.text('Tải lên ngay'));
      await tester.pumpAndSettle();
      final created = repo.calls.indexWhere(
        (x) => x.startsWith('createProject'),
      );
      expect(created, isNonNegative);
      expect(repo.calls.indexOf('addLog 5 1'), greaterThan(created));
      expect(results, [true]);
    },
  );

  testWidgets('chạm "+ Khác" thì con trỏ vào ô ghi chú', (tester) async {
    final c = await _open(tester, repo: FakeContractorRepository());
    _shoot(c);
    await tester.pump();
    await _review(tester);
    await tester.tap(find.text('+ Khác'));
    await tester.pumpAndSettle();
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.focusNode.hasFocus, isTrue);
  });

  testWidgets('tải lỗi thì báo và giữ ảnh để thử lại', (tester) async {
    final repo = FakeContractorRepository();
    final c = await _open(tester, repo: repo, projectId: 5);
    _shoot(c);
    await tester.pump();
    await _review(tester);
    repo.nextError = const ApiException('Mất mạng.');
    await tester.tap(find.text('Tải lên ngay'));
    await tester.pumpAndSettle();
    expect(
      find.text('Mất mạng. Ảnh vẫn còn đây, bấm Tải lên để thử lại.'),
      findsOneWidget,
    );
    expect(find.text('Tải lên ngay'), findsOneWidget);
  });

  testWidgets(
    'mất mạng khi so dự án: báo lỗi mạng, chưa tạo dự án; bấm Tải lên thử lại',
    (tester) async {
      final repo = FakeContractorRepository();
      final c = await _open(tester, repo: repo);
      _shoot(c);
      await tester.pump();
      repo.nextError = const ApiException('Mất mạng.');
      await _review(tester);
      expect(find.text('Mất mạng.'), findsOneWidget);
      expect(repo.calls.where((x) => x.startsWith('createProject')), isEmpty);
      expect(repo.calls.where((x) => x.startsWith('addLog')), isEmpty);
      await tester.tap(find.text('Tải lên ngay'));
      await tester.pumpAndSettle();
      expect(
        repo.calls.where((x) => x.startsWith('createProject')),
        hasLength(1),
      );
      expect(repo.calls, contains('addLog 5 1'));
    },
  );

  testWidgets('màn xác nhận ghi giờ chụp ảnh đầu tiên, không phải giờ mở', (
    tester,
  ) async {
    final c = await _open(tester, repo: FakeContractorRepository());
    _shoot(c);
    await tester.pump();
    await _review(tester);
    expect(
      find.textContaining(ntReviewClock(DateTime.utc(2026, 12, 5))),
      findsOneWidget,
    );
  });

  testWidgets('tải lên xong: không chuyển sang báo cáo cho khách hàng', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    final results = <Object?>[];
    final c = await _open(tester, repo: repo, projectId: 5, results: results);
    _shoot(c);
    await tester.pump();
    await _review(tester);
    await tester.tap(find.text('Tải lên ngay'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('addLog 5 1'));
    expect(find.text('Báo cáo cho khách hàng'), findsNothing);
    expect(find.textContaining('Trang /nt/projects'), findsNothing);
    expect(results, [true]);
  });

  testWidgets('tải xong không có báo cáo: báo đã lưu, đóng màn chụp', (
    tester,
  ) async {
    final repo = FakeContractorRepository()
      ..uploadData = const NtUploadResult(
        logId: null,
        photos: 1,
        videos: 0,
        skipped: [],
        message: '',
      );
    final results = <Object?>[];
    final c = await _open(tester, repo: repo, projectId: 5, results: results);
    _shoot(c);
    await tester.pump();
    await _review(tester);
    await tester.tap(find.text('Tải lên ngay'));
    await tester.pumpAndSettle();
    expect(results, [true]);
    expect(find.text('Đã lưu nhật ký.'), findsOneWidget);
  });

  testWidgets('lưu ảnh vào máy lỗi: vẫn tải lên, báo một câu', (tester) async {
    final repo = FakeContractorRepository()
      ..uploadData = NtUploadResult.fromJson(ntUploadJson(logId: null));
    final gallery = FakeGallerySaver()
      ..error = const GallerySaveException('máy hết dung lượng.');
    final c = await _open(
      tester,
      repo: repo,
      projectId: 5,
      settings: FakeContractorSettingsStore()..saveToDevice = true,
      gallery: gallery,
    );
    _shoot(c);
    await tester.pump();
    await _review(tester);
    await tester.tap(find.text('Tải lên ngay'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('addLog 5 1'));
    expect(gallery.saved, isEmpty);
    expect(
      find.text(
        'Chưa lưu được ảnh vào máy: máy hết dung lượng.\n'
        'Bỏ qua: nhat-ky-3.jpg: ảnh đã có trong dự án\n'
        'Đã lưu nhật ký.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Chụp thêm quay lại máy ảnh; thoát khi còn ảnh phải hỏi lại', (
    tester,
  ) async {
    final results = <Object?>[];
    final c = await _open(
      tester,
      repo: FakeContractorRepository(),
      results: results,
    );
    _shoot(c);
    await tester.pump();
    await _review(tester);
    expect(find.text('Đã chụp 1 ảnh'), findsOneWidget);
    expect(find.text('Chụp tiếp'), findsNothing);
    await tester.tap(find.text('Chụp thêm'));
    await tester.pumpAndSettle();
    expect(find.text('1 ảnh'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng máy ảnh'));
    await tester.pumpAndSettle();
    expect(find.text('Bỏ ảnh vừa chụp?'), findsOneWidget);
    await tester.tap(find.text('Bỏ'));
    await tester.pumpAndSettle();
    expect(results, [null]);
  });

  testWidgets('Bỏ qua: hỏi lại, đồng ý thì rời màn chụp không tải lên', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    final results = <Object?>[];
    final c = await _open(tester, repo: repo, projectId: 5, results: results);
    _shoot(c);
    await tester.pump();
    await _review(tester);
    await tester.tap(find.text('Bỏ qua'));
    await tester.pumpAndSettle();
    expect(find.text('Bỏ ảnh vừa chụp?'), findsOneWidget);
    await tester.tap(find.text('Bỏ'));
    await tester.pumpAndSettle();
    expect(results, [null]);
    expect(repo.calls.where((call) => call.startsWith('addLog')), isEmpty);
  });

  testWidgets('ảnh đã lưu vào máy: Bỏ qua nói rõ ảnh vẫn còn trong máy', (
    tester,
  ) async {
    final results = <Object?>[];
    final c = await _open(
      tester,
      repo: FakeContractorRepository(),
      projectId: 5,
      results: results,
      settings: FakeContractorSettingsStore()..saveToDevice = true,
    );
    _shoot(c, 2);
    await c.saveShots();
    await tester.pump();
    await _review(tester);
    expect(find.text('Đã lưu 2 ảnh về máy'), findsOneWidget);
    await tester.tap(find.text('Bỏ qua'));
    await tester.pumpAndSettle();
    expect(find.text('Không tải lên nhật ký?'), findsOneWidget);
    expect(
      find.text('Ảnh vẫn còn trong máy nhưng không lên hồ sơ năng lực.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(AppButton, 'Bỏ qua').last);
    await tester.pumpAndSettle();
    expect(results, [null]);
  });

  testWidgets('rộng 360, chữ 1.3: máy ảnh và màn xác nhận không tràn', (
    tester,
  ) async {
    final c = await _open(
      tester,
      repo: FakeContractorRepository(),
      textScale: 1.3,
    );
    expect(tester.takeException(), isNull);
    _shoot(c, 4);
    c.toggleCategory('Đổ bê tông');
    await tester.pump();
    await _review(tester);
    expect(find.text('Tải lên ngay'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
