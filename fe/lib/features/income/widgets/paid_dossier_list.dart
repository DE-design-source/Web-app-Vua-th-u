import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/income/income_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Các hồ sơ được trả trong phiếu chi: ảnh bìa, mã + số ảnh đạt, địa chỉ, tiền.
class PaidDossierList extends StatelessWidget {
  const PaidDossierList({
    super.key,
    required this.dossiers,
    required this.photo,
  });

  final List<PaidDossierModel> dossiers;

  /// Ảnh bìa của hồ sơ theo mã ảnh.
  final AppPhotoSource Function(int photoId) photo;

  @override
  Widget build(BuildContext context) {
    final divider = Divider(height: 1, color: AppColors.of(context).border);
    return AppCard(
      padded: false,
      child: Column(
        children: [
          for (final (i, dossier) in dossiers.indexed) ...[
            if (i > 0) divider,
            _Row(dossier: dossier, photo: photo),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.dossier, required this.photo});

  final PaidDossierModel dossier;
  final AppPhotoSource Function(int photoId) photo;

  @override
  Widget build(BuildContext context) {
    final cover = dossier.coverId;
    final total = dossier.photosTotal;
    return InkWell(
      onTap: () => Navigator.pushNamed(context, AppRoutes.dossier(dossier.id)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s3),
        child: Row(
          spacing: AppSpace.s3,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: SizedBox.square(
                dimension: AppSize.control,
                child: cover == null
                    ? ColoredBox(
                        color: AppColors.of(context).surfaceAlt,
                        child: Icon(
                          AppIcons.image,
                          size: AppSize.icon,
                          color: toneColor(context, AppTone.subtle),
                        ),
                      )
                    : AppPhoto(source: photo(cover), label: dossier.code),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    total == null
                        ? dossier.code
                        : '${dossier.code}  ${dossier.photosValid}/$total '
                              'ảnh đạt',
                    size: AppTextSize.small,
                    tone: AppTone.muted,
                  ),
                  AppText(
                    dossier.address.isNotEmpty
                        ? dossier.address
                        : 'Chưa có địa chỉ',
                    strong: true,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            AppText(formatMoney(dossier.amount), bold: true),
            Icon(
              AppIcons.next,
              size: AppSize.icon,
              color: toneColor(context, AppTone.subtle),
            ),
          ],
        ),
      ),
    );
  }
}
