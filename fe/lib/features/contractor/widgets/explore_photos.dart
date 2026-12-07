import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Ảnh mới nhất của một tin Khám phá: 1 ảnh lớn, ảnh còn lại xếp cột bên phải, "+N" ở ảnh cuối.
class ExplorePhotos extends StatelessWidget {
  const ExplorePhotos({super.key, required this.urls, required this.total});

  /// Link đầy đủ của ảnh nhỏ (tối đa 4).
  final List<String> urls;

  /// Tổng số ảnh của nhật ký.
  final int total;

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) return const SizedBox.shrink();
    final more = total - urls.length;
    int moreAt(int i) => i == urls.length - 1 && more > 0 ? more : 0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: urls.length == 1
            ? _ExploreTile(url: urls[0], more: moreAt(0))
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s1,
                children: [
                  Expanded(
                    flex: 2,
                    child: _ExploreTile(url: urls[0], more: moreAt(0)),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.s1,
                      children: [
                        for (var i = 1; i < urls.length; i++)
                          Expanded(
                            child: _ExploreTile(url: urls[i], more: moreAt(i)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ExploreTile extends StatelessWidget {
  const _ExploreTile({required this.url, required this.more});

  final String url;
  final int more;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      AppPhoto(source: AppPhotoSource(url, const {})),
      if (more > 0)
        ColoredBox(
          color: AppColors.of(context).overlay,
          child: Center(
            child: AppText(
              '+$more',
              size: AppTextSize.large,
              tone: AppTone.onBrand,
              bold: true,
            ),
          ),
        ),
    ],
  );
}
