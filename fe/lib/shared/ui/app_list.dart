import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.tone = AppTone.normal,
    this.large = false,
  });

  final String title;
  final String? subtitle;

  /// Tiêu đề cỡ lớn chữ thường, mũi tên màu chữ chính.
  final bool large;
  final IconData? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.control),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
          child: Row(
            spacing: AppSpace.s3,
            children: [
              if (leading != null)
                Icon(leading, color: toneColor(context, tone)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      title,
                      tone: tone,
                      size: large ? AppTextSize.large : AppTextSize.body,
                      strong: !large,
                    ),
                    if (subtitle != null)
                      AppText(
                        subtitle!,
                        size: AppTextSize.small,
                        tone: AppTone.muted,
                      ),
                  ],
                ),
              ),
              ?trailing,
              if (trailing == null && onTap != null)
                Icon(AppIcons.next, color: large ? c.text : c.textSubtle),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chip lọc: đang chọn thì nền tối chữ trắng; [count] hiện bên phải nhãn; [dot] là chấm màu bên trái.
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.dot,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final foreground = selected ? c.bg : c.text;
    final n = count;
    final d = dot;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.text : c.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? c.text : c.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSize.controlSm),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpace.s2,
              children: [
                if (d != null)
                  Container(
                    width: AppSpace.s2,
                    height: AppSpace.s2,
                    decoration: BoxDecoration(color: d, shape: BoxShape.circle),
                  ),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: AppFont.sm,
                      fontWeight: AppFont.semibold,
                      color: foreground,
                    ),
                  ),
                ),
                if (n != null)
                  Text(
                    '$n',
                    style: TextStyle(
                      fontSize: AppFont.sm,
                      color: selected ? c.border : c.textMuted,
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

class AppStat {
  const AppStat(this.label, this.value);

  final String label;
  final String value;
}

/// Dải số liệu trên nền xanh đậm.
class AppStatBar extends StatelessWidget {
  const AppStatBar(this.stats, {super.key});

  final List<AppStat> stats;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [c.brandSoft, c.brand, c.brandStrong],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s2,
        children: [
          for (final (index, stat) in stats.indexed)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    stat.label,
                    size: AppTextSize.caption,
                    tone: AppTone.onBrandMuted,
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: AppText(
                      stat.value,
                      size: AppTextSize.large,
                      bold: true,
                      tone: index == 0 ? AppTone.accent : AppTone.onBrand,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
