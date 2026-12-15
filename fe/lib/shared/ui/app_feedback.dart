import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_notice.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

export 'package:buildmap/shared/ui/app_notice.dart'
    show AppNoticeHost, AppNoticeTone;

/// Tông của nhãn, hộp báo; khớp `tone` của máy chủ.
enum AppStatusTone {
  draft,
  warn,
  wait,
  bad,
  ok,
  done;

  static AppStatusTone of(String value) => AppStatusTone.values.firstWhere(
    (t) => t.name == value,
    orElse: () => AppStatusTone.draft,
  );

  (Color, Color) colors(BuildContext context) {
    final c = AppColors.of(context);
    return switch (this) {
      AppStatusTone.draft => (c.textMuted, c.surfaceAlt),
      AppStatusTone.warn || AppStatusTone.wait => (c.warning, c.warningTint),
      AppStatusTone.bad => (c.danger, c.dangerTint),
      AppStatusTone.ok => (c.success, c.successTint),
      AppStatusTone.done => (c.info, c.infoTint),
    };
  }
}

class AppBadge extends StatelessWidget {
  const AppBadge(this.label, {super.key, this.tone = AppStatusTone.draft});

  final String label;
  final AppStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final (foreground, background) = tone.colors(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s2,
        vertical: AppSpace.s1,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: AppFont.xs,
          fontWeight: AppFont.semibold,
          color: foreground,
        ),
      ),
    );
  }
}

class AppAlert extends StatelessWidget {
  const AppAlert(this.message, {super.key, this.tone = AppStatusTone.wait});

  final String message;
  final AppStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final (foreground, background) = tone.colors(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s3),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s2,
          children: [
            Icon(
              tone == AppStatusTone.ok ? AppIcons.check : AppIcons.info,
              size: AppSize.icon,
              color: foreground,
            ),
            Expanded(
              child: Text(
                message,
                style: TextStyle(fontSize: AppFont.sm, color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppLoading extends StatelessWidget {
  const AppLoading({super.key, this.label = 'Đang tải'});

  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpace.s8),
      child: CircularProgressIndicator(
        semanticsLabel: label,
        color: AppColors.of(context).accent,
      ),
    ),
  );
}

/// Trạng thái rỗng hoặc lỗi, kèm một việc để làm tiếp.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    this.message = '',
    this.icon = AppIcons.empty,
    this.actionLabel,
    this.onAction,
    this.boxed = false,
    this.actionIcon,
  });

  const AppEmptyState.error(
    String message, {
    Key? key,
    required VoidCallback onRetry,
  }) : this(
         key: key,
         title: 'Chưa tải được',
         message: message,
         icon: AppIcons.offline,
         actionLabel: 'Thử lại',
         onAction: onRetry,
       );

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Thẻ viền mời bắt đầu: icon trong ô màu, nút chính có icon [actionIcon].
  final bool boxed;
  final IconData? actionIcon;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s2,
      children: [
        if (boxed)
          AppIconBox(icon)
        else
          Icon(icon, size: AppSize.iconLg, color: c.textSubtle),
        AppText(title, size: AppTextSize.large, strong: true),
        if (message.isNotEmpty)
          AppText(message, tone: AppTone.muted, align: TextAlign.center),
        if (actionLabel case final label?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s2),
            child: AppButton(
              label: label,
              icon: actionIcon,
              onPressed: onAction,
              variant: boxed
                  ? AppButtonVariant.primary
                  : AppButtonVariant.secondary,
              expand: false,
            ),
          ),
      ],
    );
    if (!boxed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s8),
          child: content,
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s5),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderStrong),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: content,
    );
  }
}

/// Báo kết quả một thao tác. Có [AppNoticeHost] (app thật) thì hiện ở mép trên,
/// nổi trên mọi thứ; không có (một trang lẻ trong test) thì hiện ở lớp phủ gốc.
void showAppSnackBar(
  BuildContext context,
  String message, {
  AppNoticeTone tone = AppNoticeTone.info,
}) {
  if (AppNoticeHost.maybeOf(context) case final host?) {
    return host.show(message, tone);
  }
  showAppNoticeOverlay(context, message, tone);
}

/// Báo thao tác đã xong.
void showAppSuccess(BuildContext context, String message) =>
    showAppSnackBar(context, message, tone: AppNoticeTone.success);

/// Báo thao tác thất bại, kèm câu lỗi.
void showAppError(BuildContext context, String message) =>
    showAppSnackBar(context, message, tone: AppNoticeTone.error);
