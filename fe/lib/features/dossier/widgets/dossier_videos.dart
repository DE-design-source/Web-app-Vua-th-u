import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/widgets/photo_viewer.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_detail_media.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// 714 KB, 1,2 MB (dấu phẩy thập phân như formatDistance).
String videoSizeText(int bytes) => bytes < 1048576
    ? '${(bytes / 1024).round()} KB'
    : '${(bytes / 1048576).toStringAsFixed(1).replaceAll('.', ',')} MB';

/// "Video công trình · n": ô video, nút quay và chọn video.
class DossierVideos extends StatelessWidget {
  const DossierVideos({
    super.key,
    required this.controller,
    required this.detail,
    required this.maxVideos,
    required this.videoBonus,
    required this.onRecord,
    required this.onPick,
    required this.onPlay,
  });

  final DossierDetailController controller;
  final DossierDetailModel detail;
  final int maxVideos;
  final int videoBonus;
  final VoidCallback onRecord;
  final VoidCallback onPick;
  final void Function(DossierVideoModel video) onPlay;

  Future<void> _onDelete(BuildContext context, int id, int number) async {
    final ok = await showAppConfirmDialog(
      context,
      title: 'Xoá video $number?',
      message: 'Video sẽ bị xoá khỏi hồ sơ.',
      confirmLabel: 'Xoá video',
    );
    if (!ok) return;
    final deleted = await controller.deleteVideo(id);
    if (!context.mounted) return;
    reportDossierDelete(
      context,
      controller,
      ok: deleted,
      done: 'Đã xoá video $number.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final videos = detail.videos;
    final idle = controller.busy.isEmpty;
    final canAdd = controller.mediaEditable && videos.length < maxVideos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        AppSectionHeader(
          'Video công trình · ${videos.length}',
          trailing: 'tối đa $maxVideos',
          small: true,
        ),
        if (videos.isNotEmpty)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: AppSpace.s2,
              crossAxisSpacing: AppSpace.s2,
            ),
            itemCount: videos.length,
            itemBuilder: (context, index) {
              final video = videos[index];
              return AppVideoTile(
                label: '${index + 1} · ${videoSizeText(video.size)}',
                playLabel: 'Phát video ${index + 1}',
                onPlay: () => onPlay(video),
                action: controller.mediaEditable
                    ? AppIconButton(
                        icon: AppIcons.delete,
                        label: 'Xoá video ${index + 1}',
                        color: AppColors.of(context).onBrand,
                        onPressed: idle
                            ? () => _onDelete(context, video.id, index + 1)
                            : null,
                      )
                    : null,
              );
            },
          ),
        if (canAdd)
          Row(
            spacing: AppSpace.s3,
            children: [
              Expanded(
                child: AppButton(
                  variant: AppButtonVariant.brand,
                  label: 'Quay video',
                  icon: AppIcons.video,
                  loading: controller.busy == 'video',
                  onPressed: idle ? onRecord : null,
                ),
              ),
              Expanded(
                child: AppButton(
                  label: 'Chọn video',
                  icon: AppIcons.upload,
                  variant: AppButtonVariant.secondary,
                  onPressed: idle ? onPick : null,
                ),
              ),
            ],
          ),
        if (controller.mediaEditable)
          AppText(
            'Quay 1 vòng quanh công trình, tối đa 3 phút. Video không tính '
            'vào số ảnh đạt, nhưng hồ sơ có video được cộng thêm '
            '${formatMoney(videoBonus)}.',
            tone: AppTone.muted,
          ),
      ],
    );
  }
}
