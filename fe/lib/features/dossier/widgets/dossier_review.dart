import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ kiểm tra ảnh tự động: ảnh lỗi cần chụp lại, số ảnh đạt còn thiếu.
class DossierReview extends StatelessWidget {
  const DossierReview({
    super.key,
    required this.detail,
    required this.minPhotos,
  });

  final DossierDetailModel detail;
  final int minPhotos;

  /// Có điều gì cần xem không.
  static bool needed(DossierDetailModel detail, int minPhotos) =>
      detail.editable &&
      (detail.validPhotos < minPhotos ||
          detail.photos.any((p) => p.problems.isNotEmpty));

  @override
  Widget build(BuildContext context) {
    final bad = [
      for (final (i, photo) in detail.photos.indexed)
        if (photo.problems.isNotEmpty) (i + 1, photo.problems.join(', ')),
    ];
    final missing = minPhotos - detail.validPhotos;
    final points = bad.length + (missing > 0 ? 1 : 0);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s3,
            children: [
              const AppIconBox(AppIcons.sparkle, warm: true),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      'Kiểm tra ảnh: $points điểm cần xem',
                      size: AppTextSize.large,
                      strong: true,
                    ),
                    AppText(
                      '${detail.validPhotos}/${detail.photos.length} ảnh đạt'
                      ' · giờ chụp, vị trí, ảnh trùng',
                      size: AppTextSize.small,
                      tone: AppTone.muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          for (final (number, reason) in bad)
            _Line(AppIcons.image, 'Ảnh $number: $reason — xoá và chụp lại'),
          if (missing > 0)
            _Line(
              AppIcons.failed,
              'Cần thêm $missing ảnh đạt để được trả tiền '
              '(đủ $minPhotos ảnh)',
            ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpace.s2,
    children: [
      Icon(icon, size: AppSize.icon, color: toneColor(context, AppTone.danger)),
      Expanded(child: AppText(text)),
    ],
  );
}
