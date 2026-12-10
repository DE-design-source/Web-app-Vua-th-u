import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/guest_sign_in.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../features/contractor/fake_gallery_saver.dart';
import '../support/fake_capture_settings_store.dart';
import '../support/fakes.dart';

const Map<String, Object?> _contractorMe = {
  'user': {
    'id': 9,
    'username': '0900000009',
    'name': 'Nhà thầu B',
    'role': 'nhathau',
    'bank': '',
    'locked': 0,
    'created_at': '2026-12-01T07:00:00+07:00',
    'updated_at': '2026-12-01T07:00:00+07:00',
  },
  'bank': emptyBankJson,
  'money': moneyJson,
  'todo': 0,
};

/// Màn chụp giả đè lên trang gốc; route /login giả: đăng nhập (khi có [signIn]) rồi đóng lại.
Future<(AppDeps, List<bool>)> _open(
  WidgetTester tester, {
  Map<String, Object?>? signIn,
  bool saveToDevice = false,
}) async {
  final server = FakeServer()..on('GET /config', configJson);
  if (signIn != null) server.on('GET /me', signIn);
  final deps = AppDeps(
    api: server.client(),
    store: FakeSessionStore(),
    gallery: FakeGallerySaver(),
    captureSettings: FakeCaptureSettingsStore(saveToDevice: saveToDevice),
  );
  await deps.session.start();
  final results = <bool>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: const AppPage(title: 'Gốc', body: SizedBox.shrink()),
      onGenerateRoute: (settings) => MaterialPageRoute<Object?>(
        settings: settings,
        builder: (context) => settings.name == AppRoutes.login
            ? _FakeLogin(deps: deps, signIn: signIn != null)
            : AppPage(
                title: 'Chụp',
                body: Builder(
                  builder: (context) => GestureDetector(
                    onTap: () async =>
                        results.add(await guestSignIn(context, deps)),
                    child: const Text('Gửi'),
                  ),
                ),
              ),
      ),
    ),
  );
  final navigator = tester.state<NavigatorState>(find.byType(Navigator));
  navigator.pushNamed('/capture').ignore();
  await tester.pumpAndSettle();
  return (deps, results);
}

class _FakeLogin extends StatelessWidget {
  const _FakeLogin({required this.deps, required this.signIn});

  final AppDeps deps;
  final bool signIn;

  Future<void> _onTap(BuildContext context) async {
    if (signIn) await deps.session.signIn('tok', '0900000001');
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => _onTap(context),
    child: const Text('Đăng nhập giả'),
  );
}

/// Bấm Gửi: hiện tấm mời đăng nhập, rồi chọn [choice].
Future<void> _sendAndPick(WidgetTester tester, String choice) async {
  await tester.tap(find.text('Gửi'));
  await tester.pumpAndSettle();
  expect(
    find.text('Bạn phải đăng nhập để thực hiện tính năng này'),
    findsOneWidget,
  );
  expect(find.text('Đăng nhập giả'), findsNothing);
  await tester.ensureVisible(find.text(choice));
  await tester.pumpAndSettle();
  await tester.tap(find.text(choice));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('chọn Để sau: false, không mở đăng nhập, ở lại màn chụp', (
    tester,
  ) async {
    final (deps, results) = await _open(tester);
    await _sendAndPick(tester, 'Để sau');
    expect(results, [false]);
    expect(find.text('Đăng nhập giả'), findsNothing);
    expect(
      find.text('Bạn phải đăng nhập để thực hiện tính năng này'),
      findsNothing,
    );
    expect(find.text('Gửi'), findsOneWidget);
    expect(deps.session.isGuest, isTrue);
  });

  testWidgets('vẫn là khách sau khi đóng đăng nhập: false, ở lại màn chụp', (
    tester,
  ) async {
    final (deps, results) = await _open(tester);
    expect(deps.session.isGuest, isTrue);
    await _sendAndPick(tester, 'Tạo tài khoản');
    expect(find.text('Đăng nhập giả'), findsOneWidget);
    await tester.tap(find.text('Đăng nhập giả'));
    await tester.pumpAndSettle();
    expect(results, [false]);
    expect(find.text('Gửi'), findsOneWidget);
  });

  testWidgets('đăng nhập bằng CTV: true, ở lại màn chụp để tải', (
    tester,
  ) async {
    final (deps, results) = await _open(tester, signIn: meJson);
    await _sendAndPick(tester, 'Đăng nhập');
    await tester.runAsync(() async {
      await tester.tap(find.text('Đăng nhập giả'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(deps.session.isGuest, isFalse);
    expect(results, [true]);
    expect(find.text('Gửi'), findsOneWidget);
  });

  testWidgets('đăng nhập bằng nhà thầu: báo, đóng màn chụp, false', (
    tester,
  ) async {
    final (_, results) = await _open(tester, signIn: _contractorMe);
    await _sendAndPick(tester, 'Đăng nhập');
    await tester.runAsync(() async {
      await tester.tap(find.text('Đăng nhập giả'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(results, [false]);
    expect(find.text('Gửi'), findsNothing);
    expect(find.text('Gốc'), findsOneWidget);
    expect(find.textContaining('tài khoản nhà thầu'), findsOneWidget);
    expect(find.textContaining('hãy chụp lại'), findsOneWidget);
  });

  testWidgets(
    'nhà thầu, ảnh khách đã lưu vào máy: báo ảnh nằm trong thư viện',
    (tester) async {
      final (_, results) = await _open(
        tester,
        signIn: _contractorMe,
        saveToDevice: true,
      );
      await _sendAndPick(tester, 'Đăng nhập');
      await tester.runAsync(() async {
        await tester.tap(find.text('Đăng nhập giả'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(results, [false]);
      expect(find.textContaining('thư viện ảnh của máy'), findsOneWidget);
      expect(find.textContaining('hãy chụp lại'), findsNothing);
    },
  );
}
