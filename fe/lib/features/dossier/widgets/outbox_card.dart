import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_outbox.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Hồ sơ còn nằm trên máy, chờ có mạng để tự gửi (trang Hồ sơ).
class OutboxCard extends StatelessWidget {
  const OutboxCard({super.key, required this.item});

  final OutboxItem item;

  @override
  Widget build(BuildContext context) {
    final id = item.dossierId;
    return AppCard(
      child: Row(
        spacing: AppSpace.s3,
        children: [
          SizedBox(
            width: AppSize.thumb,
            child: AppPhotoTile(photo: AppPhoto(bytes: item.cover)),
          ),
          Expanded(
            child: AppText(
              id == null
                  ? item.mediaLabel
                  : '${dossierCode(id)} · ${item.mediaLabel}',
              strong: true,
            ),
          ),
          const AppPill('Chờ gửi', tone: AppStatusTone.wait),
        ],
      ),
    );
  }
}
