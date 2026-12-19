import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/features/contractor/pages/contractor_account_page.dart';
import 'package:buildmap/features/contractor/widgets/account_switch_tile.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';
import '../fake_contractor_repository.dart';
import '../fake_contractor_settings_store.dart';
import 'home_harness.dart';

class _Harness {
  _Harness({FakeContractorSettingsStore? settings})
    : settings = settings ?? FakeContractorSettingsStore();

  final FakeContractorRepository repo = FakeContractorRepository();
  final FakeContractorSettingsStore settings;
  final List<String> pushed = [];
  final List<Uri> opened = [];
  final List<String> copied = [];
  late final SessionController session;
  int feedback = 0;

  Future<void> open(WidgetTester tester, {bool withFeedback = true}) async {
    final api = signedInServer().client();
    session = SessionController(
      api: api,
      repository: SessionRepository(api),
      store: FakeSessionStore(token: 'tok'),
    );
    await session.start();
    await pumpHomePage(
      tester,
      ContractorAccountPage(
        repo: repo,
        session: session,
        settings: settings,
        onFeedback: withFeedback ? () => feedback++ : null,
        open: (uri) async {
          opened.add(uri);
          return true;
        },
        copy: (text) async => copied.add(text),
      ),
      pushed: pushed,
    );
  }
}

void main() {
  testWidgets('hiện công ty, các mục cài đặt và phiên bản', (tester) async {
    final h = _Harness();
    await h.open(tester);

    expect(find.text('Cài đặt hồ sơ'), findsOneWidget);
    expect(find.text('Công Ty TNHH Xây Dựng Hùng Phát'), findsWidgets);
    expect(find.text('HP'), findsOneWidget);
    expect(find.text('Nhà thầu · Xem hồ sơ cá nhân'), findsOneWidget);
    expect(find.text('Ảnh & thương hiệu'), findsOneWidget);
    expect(find.text('Logo trên ảnh'), findsOneWidget);
    expect(find.text('Thay bằng logo công ty bạn'), findsOneWidget);
    expect(find.text('Chia sẻ hồ sơ năng lực'), findsOneWidget);
    expect(find.text('Lưới căn khung'), findsOneWidget);
    expect(find.text('Lưu ảnh vào máy'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Lưới căn khung')).dy,
      lessThan(tester.getTopLeft(find.text('Lưu ảnh vào máy')).dy),
    );
    expect(find.text('Khác'), findsOneWidget);
    expect(find.text('Hỗ trợ & góp ý'), findsOneWidget);
    expect(find.text('Hồ sơ công ty'), findsNothing);
    expect(find.text('Đăng xuất'), findsOneWidget);
    expect(find.text('Xoá tài khoản'), findsOneWidget);
    expect(find.textContaining('Vua Thầu Map · phiên bản'), findsOneWidget);

    await tester.tap(find.text('Hỗ trợ & góp ý'));
    expect(h.feedback, 1);
  });

  testWidgets('không có góp ý thì ẩn dòng Hỗ trợ, vẫn có Ngôn ngữ', (
    tester,
  ) async {
    final h = _Harness();
    await h.open(tester, withFeedback: false);

    expect(find.text('Hỗ trợ & góp ý'), findsNothing);
    expect(find.text('Ngôn ngữ'), findsOneWidget);
  });

  testWidgets('mở Logo trên ảnh và hồ sơ cá nhân, quay lại thì tải lại', (
    tester,
  ) async {
    final h = _Harness();
    await h.open(tester);

    await tester.tap(find.text('Logo trên ảnh'));
    await tester.pumpAndSettle();
    expect(h.pushed, ['/nt/logo']);
    await popStub(tester);

    await tester.tap(find.text('Nhà thầu · Xem hồ sơ cá nhân'));
    await tester.pumpAndSettle();
    expect(h.pushed.last, '/nt/profile');
    await popStub(tester);
    expect(h.repo.calls.where((c) => c == 'home'), hasLength(3));
  });

  testWidgets('quay về từ Logo mà tải lại lỗi: báo lỗi, giữ nội dung', (
    tester,
  ) async {
    final h = _Harness();
    await h.open(tester);
    await tester.tap(find.text('Logo trên ảnh'));
    await tester.pumpAndSettle();
    h.repo.nextError = const ApiException('Mất mạng');
    await popStub(tester);

    expect(find.text('Mất mạng'), findsOneWidget);
    expect(find.text('Logo trên ảnh'), findsOneWidget);
  });

  testWidgets('chia sẻ hồ sơ năng lực: chép lời nhắn và mở Zalo', (
    tester,
  ) async {
    final h = _Harness();
    await h.open(tester);

    await tester.tap(find.text('Chia sẻ hồ sơ năng lực'));
    await tester.pumpAndSettle();
    expect(h.repo.calls.last, 'portfolio');
    expect(find.text('test/nt/9-abc'), findsOneWidget);

    await tester.tap(find.text('Chép lời nhắn và link'));
    await tester.pumpAndSettle();
    expect(h.copied.single, endsWith('\nhttp://test/nt/9-abc'));

    await tester.tap(find.text('Mở Zalo gửi khách'));
    await tester.pumpAndSettle();
    expect(h.opened.single.toString(), 'https://zalo.me/');
  });

  testWidgets('lấy link hồ sơ lỗi thì báo', (tester) async {
    final h = _Harness();
    await h.open(tester);
    h.repo.nextError = const ApiException('Mất mạng');

    await tester.tap(find.text('Chia sẻ hồ sơ năng lực'));
    await tester.pumpAndSettle();

    expect(find.text('Mất mạng'), findsOneWidget);
  });

  testWidgets('bật lưới căn khung lưu trên máy', (tester) async {
    final h = _Harness();
    await h.open(tester);

    await tester.tap(find.text('Lưới căn khung'));
    await tester.pumpAndSettle();

    expect(h.settings.grid, isTrue);
  });

  testWidgets('bật lưu ảnh vào máy lưu trên máy, tắt lại được', (tester) async {
    final h = _Harness();
    await h.open(tester);

    await tester.tap(find.text('Lưu ảnh vào máy'));
    await tester.pumpAndSettle();
    expect(h.settings.saveToDevice, isTrue);
    expect(h.settings.grid, isFalse);

    await tester.tap(find.text('Lưu ảnh vào máy'));
    await tester.pumpAndSettle();
    expect(h.settings.saveToDevice, isFalse);
  });

  testWidgets('đăng xuất phải xác nhận', (tester) async {
    final h = _Harness();
    await h.open(tester);

    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng xuất?'), findsOneWidget);
    await tester.tap(find.text('Đăng xuất').last);
    await tester.pumpAndSettle();

    expect(h.session.status, SessionStatus.signedOut);
  });

  testWidgets('xoá tài khoản xác nhận rồi đăng xuất', (tester) async {
    final h = _Harness();
    await h.open(tester);

    await tester.tap(find.text('Xoá tài khoản'));
    await tester.pumpAndSettle();
    expect(find.text('Xoá vĩnh viễn tài khoản?'), findsOneWidget);
    await tester.tap(find.text('Xoá tài khoản').last);
    await tester.pumpAndSettle();

    expect(h.repo.calls.last, 'deleteAccount');
    expect(h.session.status, SessionStatus.signedOut);
    expect(h.session.notice, SessionController.deletedNotice);
    expect(h.session.lastRole, isNull);
  });

  testWidgets('tải lỗi thì có nút thử lại', (tester) async {
    final h = _Harness();
    h.repo.nextError = const ApiException('Mất mạng');
    await h.open(tester);

    expect(find.text('Mất mạng'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Logo trên ảnh'), findsOneWidget);
    expect(find.byType(ContractorAccountPage), findsOneWidget);
  });

  testWidgets('bật / tắt lưới căn khung: báo đã bật, đã tắt', (tester) async {
    final h = _Harness();
    await h.open(tester);

    await tester.tap(find.text('Lưới căn khung'));
    await tester.pumpAndSettle();
    expect(find.text('Đã bật lưới căn khung.'), findsOneWidget);

    await tester.tap(find.text('Lưới căn khung'));
    await tester.pumpAndSettle();
    expect(find.text('Đã tắt lưới căn khung.'), findsOneWidget);
  });

  testWidgets('máy không lưu được cài đặt: báo lỗi, công tắc trở lại', (
    tester,
  ) async {
    final h = _Harness(settings: _FailingSettings());
    await h.open(tester);

    await tester.tap(find.text('Lưu ảnh vào máy'));
    await tester.pumpAndSettle();

    expect(
      find.text('Không lưu được cài đặt lưu ảnh vào máy. Thử lại.'),
      findsOneWidget,
    );
    final tile = find.ancestor(
      of: find.text('Lưu ảnh vào máy'),
      matching: find.byType(AccountSwitchTile),
    );
    expect(tester.widget<AccountSwitchTile>(tile).value, isFalse);
  });

  testWidgets('đăng xuất xong thì báo', (tester) async {
    final h = _Harness();
    await h.open(tester);

    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng xuất').last);
    await tester.pumpAndSettle();

    expect(find.text('Đã đăng xuất.'), findsOneWidget);
  });

  testWidgets('xoá tài khoản lỗi thì báo, vẫn đăng nhập', (tester) async {
    final h = _Harness();
    await h.open(tester);
    h.repo.nextError = const ApiException('Không xoá được tài khoản');

    await tester.tap(find.text('Xoá tài khoản'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xoá tài khoản').last);
    await tester.pumpAndSettle();

    expect(find.text('Không xoá được tài khoản'), findsOneWidget);
    expect(h.session.status, SessionStatus.signedIn);
  });
}

/// Kho cài đặt hỏng: ghi lưu ảnh vào máy thì lỗi.
class _FailingSettings extends FakeContractorSettingsStore {
  @override
  Future<void> writeSaveToDevice(bool on) async =>
      throw PlatformException(code: 'storage');
}
