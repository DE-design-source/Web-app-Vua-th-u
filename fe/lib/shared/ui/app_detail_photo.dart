import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_detail_media.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khối ảnh ghép: một ảnh lớn bên trái, lưới ảnh nhỏ bên phải, nút nổi ở góc.
/// Khi [collapsed] chỉ còn nút để mở lại.
class AppPhotoMosaic extends StatelessWidget {
  const AppPhotoMosaic({
    super.key,
    required this.photos,
    required this.onOpen,
    required this.collapsed,
    required this.toggleLabel,
    required this.onToggle,
  });

  /// Ảnh đã dựng sẵn; dùng tối đa 5 ảnh đầu.
  final List<Widget> photos;
  final ValueChanged<int> onOpen;
  final bool collapsed;
  final String toggleLabel;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final toggle = _ToggleButton(label: toggleLabel, onPressed: onToggle);
    if (collapsed || photos.isEmpty) {
      return Align(alignment: Alignment.centerRight, child: toggle);
    }
    final side = [for (var i = 1; i < photos.length && i < 5; i++) i];
    final columns = side.length > 2 ? 2 : 1;
    final rows = [
      for (var i = 0; i < side.length; i += columns)
        side.sublist(i, (i + columns).clamp(0, side.length)),
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: AspectRatio(
        aspectRatio: 3 / 2,
        child: Stack(
          children: [
            Positioned.fill(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s1,
                children: [
                  Expanded(child: _Cell(photos[0], () => onOpen(0))),
                  if (rows.isNotEmpty)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpace.s1,
                        children: [
                          for (final row in rows)
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: AppSpace.s1,
                                children: [
                                  for (final i in row)
                                    Expanded(
                                      child: _Cell(photos[i], () => onOpen(i)),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Positioned(right: AppSpace.s3, bottom: AppSpace.s3, child: toggle),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.photo, this.onTap);

  final Widget photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      photo,
      Material(
        color: Colors.transparent,
        child: InkWell(onTap: onTap),
      ),
    ],
  );
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: c.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.controlSm),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpace.s2,
              children: [
                Icon(AppIcons.collapse, size: AppSize.icon, color: c.text),
                AppText(label, strong: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ô ảnh vuông có số thứ tự và dấu đạt/lỗi ở góc trái, nút [action] ở góc phải.
class AppNumberedPhotoTile extends StatelessWidget {
  const AppNumberedPhotoTile({
    super.key,
    required this.photo,
    required this.number,
    required this.ok,
    this.onTap,
    this.action,
  });

  final Widget photo;
  final String number;
  final bool ok;
  final VoidCallback? onTap;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final a = action;
    return AspectRatio(
      aspectRatio: 1,
      child: Material(
        color: c.surfaceAlt,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: ok ? c.border : c.danger, width: ok ? 1 : 2),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _Cell(photo, onTap ?? () {}),
            Positioned(
              left: AppSpace.s1,
              top: AppSpace.s1,
              child: _Mark(number: number, ok: ok),
            ),
            if (a != null)
              Positioned(top: 0, right: 0, child: AppCornerAction(child: a)),
          ],
        ),
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({required this.number, required this.ok});

  final String number;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.sm);
    return Semantics(
      label: ok ? 'Ảnh $number đạt' : 'Ảnh $number chưa đạt',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(color: c.overlay, borderRadius: radius),
        child: Padding(
          padding: const EdgeInsets.only(right: AppSpace.s2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpace.s1,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: ok ? c.success : c.danger,
                  borderRadius: radius,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s1),
                  child: Icon(
                    ok ? AppIcons.done : AppIcons.failed,
                    size: AppFont.sm,
                    color: c.onBrand,
                  ),
                ),
              ),
              AppText(
                number,
                size: AppTextSize.caption,
                tone: AppTone.onBrand,
                strong: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
