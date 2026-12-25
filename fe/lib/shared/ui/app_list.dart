import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

part 'app_list_stats.dart';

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
    this.leadingTone,
  });

  final String title;
  final String? subtitle;

  /// Tiêu đề cỡ lớn chữ thường, mũi tên màu chữ chính.
  final bool large;
  final IconData? leading;

  /// Đặt icon [leading] trong ô vuông nền nhạt cùng màu (vàng, xanh, xanh lá, xám).
  final AppTone? leadingTone;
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
              if (leading case final icon?)
                switch (leadingTone) {
                  final box? => _LeadingBox(icon, box),
                  null => Icon(icon, color: toneColor(context, tone)),
                },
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

/// Ô vuông nhỏ bo góc, nền nhạt theo [tone], icon cùng tông.
class _LeadingBox extends StatelessWidget {
  const _LeadingBox(this.icon, this.tone);

  final IconData icon;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fill = switch (tone) {
      AppTone.warning || AppTone.accent => c.warningTint,
      AppTone.success => c.successTint,
      AppTone.danger => c.dangerTint,
      AppTone.primary || AppTone.info || AppTone.link => c.infoTint,
      _ => c.surfaceAlt,
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: ColoredBox(
        color: fill,
        child: SizedBox.square(
          dimension: AppSize.grid,
          child: Icon(
            icon,
            size: AppFont.lg,
            color: toneColor(
              context,
              tone == AppTone.accent ? AppTone.warning : tone,
            ),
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
    this.soft = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;
  final Color? dot;

  /// Ô bo góc cao 44, đang chọn thì nền xanh nhạt, viền và chữ xanh (vd chọn bán kính quét).
  final bool soft;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (fill, foreground, edge) = switch ((soft, selected)) {
      (true, true) => (c.primaryTint, c.primary, c.primary),
      (true, false) => (c.surface, c.text, c.borderStrong),
      (false, true) => (c.text, c.bg, c.text),
      (false, false) => (c.surface, c.text, c.border),
    };
    final n = count;
    final d = dot;
    final side = BorderSide(color: edge, width: soft && selected ? 2 : 1);
    final ShapeBorder shape = soft
        ? RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: side,
          )
        : StadiumBorder(side: side);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: fill,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(
              minHeight: AppSize.controlSm + (soft ? AppSpace.s1 : 0),
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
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
