import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/features/contractor/pages/contractor_account_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';
import '../fake_contractor_repository.dart';
import '../fake_contractor_settings_store.dart';
import 'home_harness.dart';

class _Harness {
  final FakeContractorRepository repo = FakeContractorRepository();
  final FakeContractorSettingsStore settings = FakeContractorSettingsStore();
  final List<String> pushed = [];
  final List<Uri> opened = [];
  final List<String> copied = [];
  final FakeServer server = signedInServer();
  late final SessionController session;
  int feedback = 0;

  Future<void> open(WidgetTester tester, {bool withFeedback = true}) async {
    final api = server.client();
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
    expect(find.text('Công ty TNHH Xây dựng Hùng Phát'), findsWidgets);
    expect(find.text('HP'), findsOneWidget);
    expect(find.text('Nhà thầu · Xem hồ sơ cá nhân'), findsOneWidget);
    expect(find.text('ẢNH & THƯƠNG HIỆU'), findsOneWidget);
    expect(find.text('Logo trên ảnh'), findsOneWidget);
    expect(find.text('Thay bằng logo công ty bạn'), findsOneWidget);
    expect(find.text('Chia sẻ hồ sơ năng lực'), findsOneWidget);
    expect(find.text('Lưới căn khung'), findsOneWidget);
    expect(find.text('Lưu ảnh vào máy'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Lưới căn khung')).dy,
      lessThan(tester.getTopLeft(find.text('Lưu ảnh vào máy')).dy),
    );
    expect(find.text('KHÁC'), findsOneWidget);
    expect(find.text('Hỗ trợ & góp ý'), findsOneWidget);
    expect(find.text('Hồ sơ công ty'), findsNothing);
    expect(find.text('Đăng xuất'), findsOneWidget);
    expect(find.text('Xoá tài khoản'), findsOneWidget);
    expect(find.textContaining('Vua Thầu Map · phiên bản'), findsOneWidget);
    expect(find.textContaining(' · 0900000001'), findsOneWidget);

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

  testWidgets('nhóm Tài khoản: chuyển vai trò cùng SĐT, báo kết quả', (
    tester,
  ) async {
    final h = _Harness();
    await h.open(tester);
    h.server.on('POST /auth/switch-role', {
      'access_token': 'tok2',
      'message': 'Đã chuyển sang tài khoản Doanh nghiệp.',
    });
    final row = find.text('Chuyển sang vai trò Doanh nghiệp');
    await tester.scrollUntilVisible(row, 200);
    expect(
      find.text('Dùng cùng số điện thoại, không cần đăng xuất'),
      findsOneWidget,
    );
    expect(find.text('Thanh toán & tài khoản ngân hàng'), findsOneWidget);

    await tester.tap(row);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(h.server.calls, contains('POST /auth/switch-role'));
    expect(find.text('Đã chuyển sang tài khoản Doanh nghiệp.'), findsOneWidget);
    expect(h.session.status, SessionStatus.signedIn);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });
}
