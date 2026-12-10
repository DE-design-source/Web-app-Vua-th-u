import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Nhãn tròn có chấm màu, như "• Chưa gửi", "• 5 ảnh lỗi", "• Cộng tác viên".
class AppPill extends StatelessWidget {
  const AppPill(
    this.label, {
    super.key,
    this.tone = AppStatusTone.draft,
    this.onPhoto = false,
    this.icon,
    this.solid = false,
  });

  final String label;
  final AppStatusTone tone;

  /// Đặt trên ảnh: nền trắng đặc để đọc được.
  final bool onPhoto;

  /// Icon thay cho chấm.
  final IconData? icon;

  /// Nền đặc màu của [tone], chữ trắng, không chấm; [AppStatusTone.draft] là nền tối mờ.
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (tint, light) = tone.colors(context);
    final foreground = solid ? c.onPrimary : tint;
    final background = solid
        ? switch (tone) {
            AppStatusTone.draft => c.overlay,
            AppStatusTone.done => c.primary,
            AppStatusTone.ok => c.success,
            AppStatusTone.bad => c.danger,
            AppStatusTone.warn || AppStatusTone.wait => c.warning,
          }
        : light;
    final i = icon;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s2,
        vertical: AppSpace.s1,
      ),
      decoration: BoxDecoration(
        color: onPhoto
            ? (tone == AppStatusTone.draft ? c.surface : background)
            : background,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s1,
        children: [
          if (i != null)
            Icon(i, size: AppFont.sm, color: foreground)
          else if (!solid)
            Container(
              width: AppSpace.s2 - 2,
              height: AppSpace.s2 - 2,
              decoration: BoxDecoration(
                color: foreground,
                shape: BoxShape.circle,
              ),
            ),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: solid ? AppFont.xs : AppFont.sm,
                fontWeight: solid ? AppFont.bold : AppFont.semibold,
                color: tone == AppStatusTone.draft && !solid
                    ? c.text
                    : foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ảnh đại diện tròn: nền xanh đậm, chữ cái đầu màu vàng.
class AppAvatar extends StatelessWidget {
  const AppAvatar(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final initial = words.isEmpty
        ? '?'
        : words.last.characters.first.toUpperCase();
    return Container(
      width: AppSize.header + AppSpace.s2,
      height: AppSize.header + AppSpace.s2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [c.brandStrong, c.brand, c.brandSoft]),
      ),
      child: Text(
        initial,
        style: TextStyle(
          fontSize: AppFont.xl,
          fontWeight: AppFont.bold,
          color: c.accent,
        ),
      ),
    );
  }
}
