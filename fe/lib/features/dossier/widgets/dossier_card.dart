import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/dossier/dossier_model.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_home_cover_card.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ hồ sơ: ảnh bìa lớn có nhãn trạng thái, địa chỉ và thông tin bên dưới.
class DossierCard extends StatelessWidget {
  const DossierCard({
    super.key,
    required this.dossier,
    required this.status,
    required this.cover,
    required this.onTap,
  });

  final DossierModel dossier;
  final StatusInfo status;
  final AppPhotoSource? cover;
  final VoidCallback onTap;

  static const Set<String> _editable = {'draft', 'returned'};

  @override
  Widget build(BuildContext context) {
    final bad = dossier.photosTotal - dossier.photosValid;
    final showBad = _editable.contains(dossier.status) && bad > 0;
    return AppCoverCard(
      onTap: onTap,
      cover: AppPhoto(source: cover),
      topLeft: AppPill(
        status.label,
        tone: AppStatusTone.of(status.tone),
        onPhoto: true,
      ),
      topRight: showBad
          ? AppPill('$bad ảnh lỗi', tone: AppStatusTone.bad, onPhoto: true)
          : null,
      child: _Info(dossier: dossier),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.dossier});

  final DossierModel dossier;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpace.s1,
    children: [
      AppText(
        dossier.address.isEmpty ? 'Chưa có địa chỉ' : dossier.address,
        size: AppTextSize.large,
        bold: true,
        maxLines: 2,
      ),
      AppText(
        '${dossier.code} · ${dossier.photosValid}/${dossier.photosTotal} '
        'ảnh đạt · ${formatDate(dossier.submittedAt ?? dossier.createdAt)}',
        size: AppTextSize.small,
        tone: AppTone.muted,
      ),
      if (dossier.stage.isNotEmpty || dossier.amount > 0)
        Row(
          spacing: AppSpace.s2,
          children: [
            Expanded(
              child: dossier.stage.isEmpty
                  ? const SizedBox.shrink()
                  : AppText(
                      '•  ${dossier.stage}',
                      size: AppTextSize.small,
                      tone: AppTone.info,
                      strong: true,
                    ),
            ),
            // Tiền căn phải (ui-rules mục 5).
            if (dossier.amount > 0 && dossier.status != 'rejected')
              AppText(
                formatMoney(dossier.amount),
                tone: AppTone.success,
                strong: true,
                align: TextAlign.right,
              ),
          ],
        ),
    ],
  );
}
