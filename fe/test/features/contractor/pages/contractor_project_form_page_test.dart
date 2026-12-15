import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_project_form_page.dart';
import 'package:buildmap/features/contractor/widgets/form_pick_sheet.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../contractor_json.dart';
import '../fake_contractor_repository.dart';

class _Result {
  NtProject? value;
  bool popped = false;
}

Future<List<Uint8List>> _twoPhotos(int room) async => [
  Uint8List.fromList([1]),
  Uint8List.fromList([2]),
];

Future<_Result> _open(
  WidgetTester tester,
  FakeContractorRepository repo, {
  NtProject? project,
  FormPhotoPicker pick = _twoPhotos,
}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final result = _Result();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.3)),
        child: child ?? const SizedBox.shrink(),
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                result.value = await Navigator.push<NtProject>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ContractorProjectFormPage(
                      repo: repo,
                      project: project,
                      pickPhotos: pick,
                      tileUrl: '',
                    ),
                  ),
                );
                result.popped = true;
              },
              child: const Text('Mở'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Mở'));
  await tester.pumpAndSettle();
  return result;
}

Finder _field(String label) => find.descendant(
  of: find.widgetWithText(AppTextField, label),
  matching: find.byType(TextField),
);

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> _pickAddress(WidgetTester tester) async {
  await _tap(tester, 'Chọn tỉnh');
  await tester.enterText(
    find.descendant(
      of: find.byType(FormPickSheet),
      matching: find.byType(TextField),
    ),
    'da nang',
  );
  await tester.pump();
  await _tap(tester, 'Đà Nẵng');
  await _tap(tester, 'Chọn phường');
  expect(find.text('Phường / Xã · Đà Nẵng'), findsOneWidget);
  await _tap(tester, 'Phường Thanh Khê');
}

void main() {
  testWidgets('dự án mới: đủ ô theo thứ tự, không tràn ở 360 và chữ 1.3', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);
    expect(find.text('Đăng tải dự án mới'), findsOneWidget);
    final order = [
      'Tên dự án *',
      'Địa chỉ *',
      'Tỉnh / Thành phố *',
      'Ghim trên bản đồ',
      'Loại công trình',
      'Tình trạng',
      'Hình ảnh dự án',
    ];
    final tops = [for (final t in order) tester.getTopLeft(find.text(t)).dy];
    expect(tops, [...tops]..sort());
    expect(find.text('Tạo dự án'), findsOneWidget);
    expect(find.textContaining('Tiến độ'), findsNothing);
    expect(
      find.text('Ảnh bìa đặt ở ô đầu tiên · tối đa 20 ảnh'),
      findsOneWidget,
    );
    expect(repo.calls, ['divisions']);
  });

  testWidgets('thiếu thông tin thì báo lỗi ngay dưới từng ô', (tester) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);
    await tester.tap(find.text('Tạo dự án'));
    await tester.pumpAndSettle();
    expect(find.text('Cần tên dự án.'), findsOneWidget);
    expect(find.text('Cần tỉnh / thành phố.'), findsOneWidget);
    expect(find.text('Cần phường / xã.'), findsOneWidget);
    expect(find.text('Kiểm tra lại các ô báo đỏ.'), findsOneWidget);
    expect(repo.calls, ['divisions']);
  });

  testWidgets('chọn phường trước tỉnh thì nhắc; chọn qua bảng tìm', (
    tester,
  ) async {
    await _open(tester, FakeContractorRepository());
    await _tap(tester, 'Chọn phường');
    expect(find.text('Chọn tỉnh / thành phố trước.'), findsOneWidget);
    await _pickAddress(tester);
    expect(find.text('Phường Thanh Khê, Đà Nẵng'), findsOneWidget);
  });

  testWidgets('tạo dự án: lưu, tải ảnh, trả dự án và báo', (tester) async {
    final repo = FakeContractorRepository();
    final result = await _open(tester, repo);
    await tester.enterText(_field('Tên dự án *'), 'Nhà anh Hưng');
    await _pickAddress(tester);
    await _tap(tester, 'Biệt thự');
    await _tap(tester, 'Tải ảnh lên');
    expect(find.text('Ảnh bìa'), findsOneWidget);
    expect(find.byTooltip('Bỏ ảnh 2'), findsOneWidget);

    await tester.tap(find.text('Tạo dự án'));
    await tester.pumpAndSettle();
    expect(result.popped, isTrue);
    expect(result.value?.id, 5);
    expect(repo.calls.sublist(1), [
      'createProject Nhà anh Hưng',
      'addProjectPhotos 5 2',
    ]);
    expect(repo.projectInputs.single.kind, 'Biệt thự');
    expect(find.textContaining('Đã tạo dự án Nhà anh Hưng.'), findsOneWidget);
  });

  testWidgets('đang lưu thì khoá nút; lỗi thì hiện câu báo', (tester) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);
    await tester.enterText(_field('Tên dự án *'), 'Nhà anh Hưng');
    await _pickAddress(tester);
    final gate = Completer<void>();
    repo.gate = gate.future;
    await tester.tap(find.text('Tạo dự án'));
    await tester.pump();
    expect(find.text('Đang lưu…'), findsOneWidget);
    await tester.tap(find.text('Đang lưu…'));
    gate.complete();
    await tester.pumpAndSettle();
    expect(repo.calls.where((c) => c.startsWith('create')).length, 1);
  });

  testWidgets('máy chủ báo lỗi thì hiện dưới nút, ở lại form', (tester) async {
    final repo = FakeContractorRepository();
    final result = await _open(tester, repo);
    await tester.enterText(_field('Tên dự án *'), 'Nhà anh Hưng');
    await _pickAddress(tester);
    repo.nextError = const ApiException('Tên dự án đã có.');
    await tester.tap(find.text('Tạo dự án'));
    await tester.pumpAndSettle();
    // Dưới nút và trong câu báo nổi.
    expect(find.text('Tên dự án đã có.'), findsNWidgets(2));
    expect(find.text('Kiểm tra lại các ô báo đỏ.'), findsNothing);
    expect(result.popped, isFalse);
  });

  testWidgets('lưu được dự án mà ảnh tải lỗi: báo lỗi ảnh, vẫn trả dự án', (
    tester,
  ) async {
    final repo = FakeContractorRepository()
      ..onCall = (name) {
        if (name.startsWith('addProjectPhotos')) {
          throw const ApiException('Mất mạng.');
        }
      };
    final result = await _open(tester, repo);
    await tester.enterText(_field('Tên dự án *'), 'Nhà anh Hưng');
    await _pickAddress(tester);
    await _tap(tester, 'Tải ảnh lên');
    await tester.tap(find.text('Tạo dự án'));
    await tester.pumpAndSettle();
    expect(result.value?.id, 5);
    expect(
      find.textContaining('Đã lưu dự án nhưng chưa tải được ảnh: Mất mạng.'),
      findsOneWidget,
    );
  });

  testWidgets('thoát khi chưa lưu thì hỏi lại', (tester) async {
    final result = await _open(tester, FakeContractorRepository());
    await tester.enterText(_field('Tên dự án *'), 'Nhà anh Hưng');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Thoát khi chưa lưu?'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(result.popped, isFalse);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thoát'));
    await tester.pumpAndSettle();
    expect(result.popped, isTrue);
    expect(result.value, isNull);
  });

  testWidgets('chưa nhập gì thì thoát luôn', (tester) async {
    final result = await _open(tester, FakeContractorRepository());
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(result.popped, isTrue);
  });

  testWidgets('sửa dự án: điền sẵn, tiến độ; chọn Đã hoàn thành thì có năm', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo, project: NtProject.fromJson(ntProjectJson()));
    expect(find.text('Sửa dự án'), findsOneWidget);
    expect(find.text('Nhà phố Hải Châu'), findsOneWidget);
    expect(find.text('Tiến độ: 40%'), findsOneWidget);
    expect(find.text('Dự án đã có 1 ảnh · thêm tối đa 19 ảnh'), findsOneWidget);
    expect(repo.calls, ['divisions', 'project 5']);

    await _tap(tester, 'Đã hoàn thành');
    expect(find.text('Năm hoàn thành'), findsOneWidget);
    expect(find.textContaining('Tiến độ'), findsNothing);
    await tester.tap(find.text('Lưu dự án'));
    await tester.pumpAndSettle();
    expect(repo.calls.last, 'updateProject 5 hoan_thanh');
  });

  testWidgets('không mở được thư viện ảnh thì báo', (tester) async {
    await _open(
      tester,
      FakeContractorRepository(),
      pick: (_) async => throw Exception('denied'),
    );
    await _tap(tester, 'Tải ảnh lên');
    expect(find.text('Không mở được thư viện ảnh.'), findsOneWidget);
  });

  testWidgets('Ghim trên bản đồ mở trang ghim, nhận vị trí đã chọn', (
    tester,
  ) async {
    final repo = FakeContractorRepository();
    await _open(tester, repo);
    await _tap(tester, 'Ghim trên bản đồ');
    expect(find.text('Ghim vị trí công trình'), findsOneWidget);
    // Chưa chọn chỗ thì "Dùng vị trí này" khoá: kéo bản đồ để ghim.
    await tester.drag(find.byType(FlutterMap), const Offset(40, 40));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dùng vị trí này'));
    await tester.pumpAndSettle();
    expect(find.text('Đã ghim · sửa'), findsOneWidget);
    expect(find.text('Đã ghim vị trí công trình.'), findsOneWidget);
  });
}
