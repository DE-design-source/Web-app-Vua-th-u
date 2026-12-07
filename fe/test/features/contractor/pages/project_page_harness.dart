import 'dart:async';

import 'package:buildmap/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Mở [page] đè lên một trang gốc (360 x 1600, chữ 1.3) để có thể quay lại.
/// Route có tên được mở từ trang ghi vào [routes] (tham số vào [arguments]); route đó đóng ngay, trả [result].
Future<void> openProjectPage(
  WidgetTester tester,
  WidgetBuilder page, {
  List<String>? routes,
  List<Object?>? arguments,
  Object? result,
  double textScale = 1.3,
  Size size = const Size(360, 1600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child ?? const SizedBox.shrink(),
      ),
      home: const Scaffold(body: SizedBox.shrink()),
      onGenerateRoute: (settings) {
        routes?.add(settings.name ?? '');
        arguments?.add(settings.arguments);
        return MaterialPageRoute<Object?>(
          settings: settings,
          builder: (context) => _Closer(result: result),
        );
      },
    ),
  );
  unawaited(
    navigator.currentState?.push(MaterialPageRoute<Object?>(builder: page)),
  );
  await tester.pumpAndSettle();
}

/// Trang giả của route có tên: đóng ngay sau khung hình đầu.
class _Closer extends StatefulWidget {
  const _Closer({required this.result});

  final Object? result;

  @override
  State<_Closer> createState() => _CloserState();
}

class _CloserState extends State<_Closer> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context, widget.result);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Ghi nội dung chép vào bộ nhớ tạm và các link mở bằng url_launcher.
({List<String> copied, List<String> launched}) mockProjectPlatform(
  WidgetTester tester, {
  bool opened = true,
}) {
  final copied = <String>[];
  final launched = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      final args = call.arguments as Map<Object?, Object?>;
      copied.add('${args['text']}');
    }
    return null;
  });
  const launcher = MethodChannel('plugins.flutter.io/url_launcher');
  messenger.setMockMethodCallHandler(launcher, (call) async {
    final args = call.arguments;
    if (args is Map<Object?, Object?>) launched.add('${args['url']}');
    return opened;
  });
  addTearDown(() {
    messenger
      ..setMockMethodCallHandler(SystemChannels.platform, null)
      ..setMockMethodCallHandler(launcher, null);
  });
  return (copied: copied, launched: launched);
}
