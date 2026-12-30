import 'package:buildmap/app/stable_status_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Dựng StableStatusBar dưới thanh trạng thái cao [top]; con in ra khoảng trên nó nhận được.
Future<ValueNotifier<double>> _pump(WidgetTester tester) async {
  final top = ValueNotifier<double>(24);
  addTearDown(top.dispose);
  await tester.pumpWidget(
    ValueListenableBuilder<double>(
      valueListenable: top,
      builder: (context, value, _) => MediaQuery(
        data: MediaQueryData(
          size: const Size(360, 780),
          padding: EdgeInsets.only(top: value),
          viewPadding: EdgeInsets.only(top: value),
        ),
        child: StableStatusBar(
          child: Builder(
            builder: (context) => Text(
              '${MediaQuery.paddingOf(context).top.round()}',
              textDirection: TextDirection.ltr,
            ),
          ),
        ),
      ),
    ),
  );
  return top;
}

void main() {
  testWidgets(
    'bảng chia sẻ ẩn thanh trạng thái: trang giữ nguyên khoảng trên',
    (tester) async {
      final top = await _pump(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      top.value = 0;
      await tester.pump();
      expect(find.text('24'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('24'), findsOneWidget);
      top.value = 24;
      await tester.pump(StableStatusBar.settle);
      expect(find.text('24'), findsOneWidget);
    },
  );

  testWidgets('app đang mở: khoảng trên đổi thật thì theo ngay', (
    tester,
  ) async {
    final top = await _pump(tester);
    top.value = 0;
    await tester.pump();
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets(
    'quay lại mà thanh trạng thái vẫn ẩn: hết thời gian chờ thì theo thật',
    (tester) async {
      final top = await _pump(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      top.value = 0;
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(StableStatusBar.settle);
      await tester.pump();
      expect(find.text('0'), findsOneWidget);
    },
  );
}
