import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Lưới ảnh báo cáo: 2 ảnh lớn trên, 3 ảnh nhỏ dưới; còn ảnh thì ô cuối "+N ảnh".
class OwnerReportGrid extends StatelessWidget {
  const OwnerReportGrid({
    super.key,
    required this.photos,
    required this.onOpen,
  });

  /// Link ảnh nhỏ.
  final List<String> photos;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final top = photos.length >= 2 ? 2 : 1;
    final bottom = (photos.length - top).clamp(0, 3);
    final more = photos.length - top - bottom;
    return Column(
      spacing: AppSpace.s2,
      children: [
        AspectRatio(
          aspectRatio: top == 2 ? 2.15 : 1.6,
          child: Row(
            spacing: AppSpace.s2,
            children: [
              for (var i = 0; i < top; i++)
                Expanded(
                  child: OwnerReportTile(
                    url: photos[i],
                    label: 'Xem ảnh ${i + 1}',
                    onTap: () => onOpen(i),
                  ),
                ),
            ],
          ),
        ),
        if (bottom > 0)
          AspectRatio(
            aspectRatio: 3 / 1.3,
            child: Row(
              spacing: AppSpace.s2,
              children: [
                for (var k = 0; k < 3; k++)
                  Expanded(
                    child: k < bottom
                        ? OwnerReportTile(
                            url: photos[top + k],
                            label: 'Xem ảnh ${top + k + 1}',
                            more: k == bottom - 1 ? more : 0,
                            onTap: () => onOpen(top + k),
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Một ô ảnh bo góc, bấm để xem lớn; [more] > 0 thì phủ "+N ảnh".
class OwnerReportTile extends StatelessWidget {
  const OwnerReportTile({
    super.key,
    required this.url,
    required this.label,
    required this.onTap,
    this.more = 0,
  });

  final String url;
  final String label;
  final VoidCallback onTap;
  final int more;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppPhoto(source: AppPhotoSource(url, const {})),
          if (more > 0)
            ColoredBox(
              color: AppColors.of(context).overlay,
              child: Center(
                child: AppText(
                  '+$more ảnh',
                  size: AppTextSize.large,
                  tone: AppTone.onBrand,
                  bold: true,
                ),
              ),
            ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(onTap: onTap),
          ),
        ],
      ),
    ),
  );
}
