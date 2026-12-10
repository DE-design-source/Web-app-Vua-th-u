import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Tiêu đề khu vực: chữ lớn bên trái, chữ phụ bên phải.
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader(
    this.title, {
    super.key,
    this.trailing,
    this.small = false,
  });

  final String title;
  final String? trailing;

  /// Tiêu đề nhỏ in đậm, như "Ảnh · 0/5 đạt".
  final bool small;

  @override
  Widget build(BuildContext context) {
    final t = trailing;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: AppText(
            title,
            size: small ? AppTextSize.caption : AppTextSize.large,
            tone: small ? AppTone.muted : AppTone.normal,
            strong: small,
            bold: !small,
          ),
        ),
        if (t != null) AppText(t, size: AppTextSize.small, tone: AppTone.muted),
      ],
    );
  }
}

/// Dòng có icon, tiêu đề, chữ phụ; bấm để mở nội dung bên dưới.
class AppExpandTile extends StatefulWidget {
  const AppExpandTile({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
    this.initiallyOpen = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;
  final bool initiallyOpen;

  @override
  State<AppExpandTile> createState() => _AppExpandTileState();
}

class _AppExpandTileState extends State<AppExpandTile> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final sub = widget.subtitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: _open,
          child: Material(
            color: _open ? c.surfaceAlt : Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSize.control),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
                  child: Row(
                    spacing: AppSpace.s4,
                    children: [
                      Icon(widget.icon, color: c.text),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(widget.title, size: AppTextSize.large),
                            if (sub != null)
                              AppText(
                                sub,
                                size: AppTextSize.small,
                                tone: AppTone.muted,
                              ),
                          ],
                        ),
                      ),
                      Icon(
                        _open ? AppIcons.expandMore : AppIcons.next,
                        color: c.text,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
            child: widget.child,
          ),
      ],
    );
  }
}

/// Hộp nhắc việc: nền xám, vạch đậm bên trái, icon cảnh báo và mũi tên.
class AppCallout extends StatelessWidget {
  const AppCallout({
    super.key,
    required this.title,
    required this.message,
    this.icon = AppIcons.warning,
    this.onTap,
  });

  final String title;
  final String message;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: c.surfaceAlt,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: c.borderStrong),
      ),
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: c.text, width: AppSpace.s1),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s3,
              children: [
                Icon(icon, color: c.text, size: AppSize.icon),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(title, size: AppTextSize.large, strong: true),
                      AppText(message, tone: AppTone.normal),
                    ],
                  ),
                ),
                if (onTap != null) Icon(AppIcons.next, color: c.text),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
