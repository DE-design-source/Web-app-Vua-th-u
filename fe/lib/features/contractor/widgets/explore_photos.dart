import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:material_ui/material_ui.dart';

/// Ảnh mới nhất của một tin Khám phá: một ảnh 4:3 rộng hết thẻ, "+N" ảnh còn lại, nhãn GPS.
class ExplorePhotos extends StatelessWidget {
  const ExplorePhotos({
    super.key,
    required this.url,
    required this.total,
    required this.hasGps,
  });

  /// Link đầy đủ của ảnh đầu tiên; rỗng thì không hiện.
  final String url;

  /// Tổng số ảnh của nhật ký.
  final int total;

  /// Nhật ký có toạ độ GPS.
  final bool hasGps;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return const SizedBox.shrink();
    final more = total - 1;
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppPhoto(source: AppPhotoSource(url, const {})),
          if (hasGps)
            const Positioned(
              left: AppSpace.s3,
              bottom: AppSpace.s3,
              child: AppPill(
                'Nhật ký có GPS',
                tone: AppStatusTone.ok,
                onPhoto: true,
              ),
            ),
          if (more > 0)
            Positioned(
              right: AppSpace.s3,
              bottom: AppSpace.s3,
              child: AppPill('+$more', onPhoto: true),
            ),
        ],
      ),
    );
  }
}
