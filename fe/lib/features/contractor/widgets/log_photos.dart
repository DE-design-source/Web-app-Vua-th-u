import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_detail_photo.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Ảnh ghép lớn của một nhật ký / ảnh dự án (tối đa 5 ô), nút xem tất cả ở góc.
class LogMosaic extends StatelessWidget {
  const LogMosaic({super.key, required this.photos, required this.onOpen});

  final List<AppPhotoSource> photos;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();
    final more = photos.length - 5;
    return AppPhotoMosaic(
      photos: [
        for (final (i, p) in photos.take(5).indexed)
          AppPhoto(source: p, label: 'Ảnh ${i + 1}'),
      ],
      onOpen: onOpen,
      collapsed: false,
      toggleLabel: more > 0 ? '+$more ảnh' : 'Xem ${photos.length} ảnh',
      onToggle: () => onOpen(0),
    );
  }
}

/// Hàng 3 ảnh nhỏ của một nhật ký trước đây; ảnh thừa hiện "+N" trên ô cuối.
class LogThumbs extends StatelessWidget {
  const LogThumbs({super.key, required this.photos, required this.onOpen});

  final List<AppPhotoSource> photos;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();
    final more = photos.length - 3;
    return Row(
      spacing: AppSpace.s1,
      children: [
        for (var i = 0; i < 3; i++)
          Expanded(
            child: i < photos.length
                ? _Thumb(
                    photo: photos[i],
                    label: 'Xem ảnh ${i + 1}',
                    more: i == 2 && more > 0 ? more : 0,
                    onTap: () => onOpen(i),
                  )
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.photo,
    required this.label,
    required this.more,
    required this.onTap,
  });

  final AppPhotoSource photo;
  final String label;
  final int more;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppPhoto(source: photo, label: label),
              if (more > 0)
                ColoredBox(
                  color: c.overlay,
                  child: Center(
                    child: AppText('+$more', tone: AppTone.onBrand, bold: true),
                  ),
                ),
              Material(
                color: Colors.transparent,
                child: InkWell(onTap: onTap),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
