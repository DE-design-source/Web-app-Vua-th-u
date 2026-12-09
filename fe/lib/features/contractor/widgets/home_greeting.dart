import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_home_controller.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Chiều cao lời chào trong dải xanh đầu trang (3 dòng, theo cỡ chữ hệ thống).
double homeGreetingHeight(TextScaler scaler) =>
    scaler.scale(
      AppFont.sm * AppFont.lineNormal +
          AppFont.xxl * AppFont.lineTight +
          AppFont.md * AppFont.lineNormal,
    ) +
    AppSpace.s4;

/// Lời chào ở đầu Trang chủ (thiết kế "App - Trang chủ Nhà thầu"): ngày, chào buổi, câu hỏi.
class HomeGreeting extends StatelessWidget {
  const HomeGreeting({super.key, required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s1,
    children: [
      AppText(
        homeToday(now),
        size: AppTextSize.small,
        tone: AppTone.onBrandMuted,
        maxLines: 1,
      ),
      AppText(
        homeGreeting(now),
        size: AppTextSize.display,
        tone: AppTone.onBrand,
        bold: true,
        maxLines: 1,
      ),
      const AppText(
        'Hôm nay bạn đang thi công ở đâu?',
        tone: AppTone.onBrandMuted,
        maxLines: 1,
      ),
    ],
  );
}
