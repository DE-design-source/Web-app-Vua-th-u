import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/widgets/log_viewer.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Dòng GPS · giờ chụp và địa chỉ dưới ảnh lớn.
class LogViewerInfoBar extends StatelessWidget {
  const LogViewerInfoBar({super.key, required this.info});

  final LogViewerInfo info;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.s4,
      AppSpace.s3,
      AppSpace.s4,
      AppSpace.s2,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s1,
      children: [
        Row(
          spacing: AppSpace.s2,
          children: [
            if (info.gps) const AppPill('GPS', tone: AppStatusTone.ok),
            Expanded(
              child: AppText(info.when, size: AppTextSize.small, strong: true),
            ),
          ],
        ),
        if (info.place.isNotEmpty)
          AppText(info.place, size: AppTextSize.caption, tone: AppTone.muted),
      ],
    ),
  );
}

/// Ảnh nhỏ ở dải cuối; ảnh đang xem có viền vàng.
class LogViewerThumb extends StatelessWidget {
  const LogViewerThumb({
    super.key,
    required this.photo,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final AppPhotoSource photo;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: Material(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(
              color: selected ? c.accent : Colors.transparent,
              width: 2,
            ),
          ),
          child: Opacity(
            opacity: selected ? 1 : 0.55,
            child: InkWell(
              onTap: onTap,
              child: AppPhoto(source: photo, label: label),
            ),
          ),
        ),
      ),
    );
  }
}
