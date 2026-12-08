import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_progress.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khung các bước tạo tài khoản: nút quay lại, nhãn vai trò, "Bước 1/2", thanh tiến độ,
/// tiêu đề lớn; [bottom] là nút cố định cuối trang.
class AppStepFrame extends StatelessWidget {
  const AppStepFrame({
    super.key,
    required this.step,
    required this.total,
    required this.title,
    required this.child,
    required this.bottom,
    this.subtitle,
    this.badge,
  });

  final int step;
  final int total;
  final String title;
  final String? subtitle;

  /// Vai trò đã chọn ở bước trước, ví dụ "Doanh nghiệp".
  final String? badge;
  final Widget child;
  final Widget bottom;

  static const double _maxWidth = 480;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final subtitle = this.subtitle;
    final badge = this.badge;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.s2,
                    AppSpace.s2,
                    AppSpace.s4,
                    0,
                  ),
                  child: Row(
                    spacing: AppSpace.s2,
                    children: [
                      if (Navigator.canPop(context))
                        AppIconButton(
                          icon: AppIcons.back,
                          label: 'Quay lại',
                          onPressed: () => Navigator.maybePop(context),
                        ),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: badge == null ? null : AppPill(badge),
                        ),
                      ),
                      AppText(
                        'Bước $step/$total',
                        size: AppTextSize.small,
                        tone: AppTone.muted,
                        strong: true,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.s4,
                    AppSpace.s2,
                    AppSpace.s4,
                    0,
                  ),
                  child: AppSegmentBar(total: total, filled: step),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    children: [
                      AppText(title, size: AppTextSize.display, bold: true),
                      if (subtitle != null) ...[
                        const SizedBox(height: AppSpace.s2),
                        AppText(subtitle, tone: AppTone.muted),
                      ],
                      const SizedBox(height: AppSpace.s6),
                      child,
                    ],
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: c.border)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    child: bottom,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
