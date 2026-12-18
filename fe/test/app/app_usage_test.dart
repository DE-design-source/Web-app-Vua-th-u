import 'dart:async';
import 'dart:convert';

import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/storage/install_id_store.dart';
import 'package:buildmap/core/storage/session_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

const _id = '3f2b8c1e-9a4d-4e7f-8b21-0c5d6e7f8a9b';

/// Đọc phiên trên máy chậm: phiên đứng ở `starting` tới khi [gate] xong.
class _SlowSessionStore extends FakeSessionStore {
  _SlowSessionStore({super.token});

  final Completer<void> gate = Completer<void>();

  @override
  Future<String> readLastPhone() async {
    await gate.future;
    return super.readLastPhone();
  }
}

List<Map<String, Object?>> _record(FakeServer server) {
  final usage = <Map<String, Object?>>[];
  server.routes['POST /public/app-usage'] = (request) {
    usage.add({
      ...jsonDecode(request.body) as Map<String, Object?>,
      'auth': request.headers['Authorization'],
    });
    return (200, ok({'ok': true}));
  };
  return usage;
}

AppDeps _deps(
  FakeServer server,
  SessionStore store, {
  InstallIdStore? installId,
}) => AppDeps(
  api: server.client(),
  store: store,
  location: const FakeLocationService(),
  installId: installId,
  guestAutoCapture: false,
  ctvAutoCapture: false,
  ntAutoCapture: false,
);

/// Mỗi test bắt đầu khi app đang ở màn hình (trạng thái vòng đời giữ lại giữa các test).
Future<void> _pumpApp(WidgetTester tester, AppDeps deps) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(BuildMapApp(deps: deps));
}

Future<List<Map<String, Object?>>> _open(
  WidgetTester tester,
  FakeServer server, {
  String? token,
  InstallIdStore? installId,
}) async {
  final usage = _record(server);
  final deps = _deps(
    server,
    FakeSessionStore(token: token),
    installId: installId,
  );
  await _pumpApp(tester, deps);
  await tester.pumpAndSettle();
  return usage;
}

void _send(WidgetTester tester, List<AppLifecycleState> states) {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

Future<void> _toBackground(WidgetTester tester) async {
  _send(tester, [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]);
  await tester.pumpAndSettle();
}

Future<void> _toForeground(WidgetTester tester) async {
  _send(tester, [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);
  await tester.pumpAndSettle();
}

List<Object?> _events(List<Map<String, Object?>> usage) => [
  for (final u in usage) u['event'],
];

void main() {
  testWidgets('mở app: báo open kèm token; xuống nền: báo close', (
    tester,
  ) async {
    final server = signedInServer();
    final usage = await _open(
      tester,
      server,
      token: 'tok',
      installId: MemoryInstallIdStore(installId: _id),
    );
    expect(usage, hasLength(1));
    expect(usage.single['install_id'], _id);
    expect(usage.single['event'], 'open');
    expect(usage.single['auth'], 'Bearer tok');
    await _toBackground(tester);
    expect(_events(usage), ['open', 'close']);
    expect(usage.last['seconds'], isA<int>());
    // Quay lại ngay: không tính lần mở mới.
    await _toForeground(tester);
    expect(_events(usage), ['open', 'close']);
  });

  testWidgets(
    'inactive (kéo thanh thông báo, hộp xin quyền) vẫn là đang dùng: không báo close',
    (tester) async {
      final server = signedInServer();
      final usage = await _open(
        tester,
        server,
        token: 'tok',
        installId: MemoryInstallIdStore(installId: _id),
      );
      _send(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
      await tester.pumpAndSettle();
      expect(_events(usage), ['open']);
    },
  );

  testWidgets('về màn hình khi phiên còn đang mở (starting): đúng 1 open', (
    tester,
  ) async {
    final server = signedInServer();
    final usage = _record(server);
    final store = _SlowSessionStore(token: 'tok');
    final deps = _deps(
      server,
      store,
      installId: MemoryInstallIdStore(installId: _id),
    );
    await _pumpApp(tester, deps);
    expect(deps.session.status, SessionStatus.starting);
    _send(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pump();
    expect(deps.session.status, SessionStatus.starting);
    expect(_events(usage), ['open']);
    store.gate.complete();
    await tester.pumpAndSettle();
    expect(deps.session.status, isNot(SessionStatus.starting));
    expect(_events(usage), ['open']);
  });

  testWidgets('khách chưa đăng nhập: vẫn báo, không có token', (tester) async {
    final server = FakeServer()..on('GET /config', configJson);
    final usage = await _open(
      tester,
      server,
      installId: MemoryInstallIdStore(installId: _id),
    );
    expect(usage.single['event'], 'open');
    expect(usage.single['auth'], isNull);
  });

  testWidgets('không truyền kho mã máy (mặc định trong test): không gửi gì', (
    tester,
  ) async {
    final server = signedInServer();
    final usage = await _open(tester, server, token: 'tok');
    await _toBackground(tester);
    expect(usage, isEmpty);
    expect(server.calls, isNot(contains('POST /public/app-usage')));
  });
}
