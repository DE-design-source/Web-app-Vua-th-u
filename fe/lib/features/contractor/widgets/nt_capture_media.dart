import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_confirm.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_detail_photo.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// "ẢNH ĐÃ CHỤP · n", lưới ảnh vừa chụp (bỏ bằng thùng rác) kèm ô "Chụp thêm", rồi danh sách video.
class NtCaptureMedia extends StatelessWidget {
  const NtCaptureMedia({super.key, required this.controller, this.onMore});

  final ContractorCaptureController controller;

  /// Ô cuối lưới: quay lại máy ảnh chụp tiếp; null thì ẩn.
  final VoidCallback? onMore;

  Future<void> _onRemove(
    BuildContext context, {
    required bool video,
    required int index,
  }) async {
    final ok = await showAppConfirmDialog(
      context,
      title: video ? 'Bỏ video này?' : 'Bỏ ảnh này?',
      message: video
          ? 'Video chưa tải lên sẽ mất.'
          : 'Ảnh chưa tải lên sẽ mất.',
      confirmLabel: 'Bỏ',
    );
    if (!ok || controller.uploading) return;
    if (video) {
      controller.removeVideoAt(index);
    } else {
      controller.removeAt(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final shots = controller.shots;
    final videos = controller.videos;
    final idle = !controller.uploading;
    final more = onMore;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        NtCaption('ẢNH ĐÃ CHỤP · ${shots.length}'),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: AppSpace.s2,
            crossAxisSpacing: AppSpace.s2,
          ),
          itemCount: shots.length + (more == null ? 0 : 1),
          itemBuilder: (context, index) => index == shots.length
              ? AppCard(
                  padded: false,
                  onTap: idle ? more : null,
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: AppSpace.s1,
                    children: [
                      Icon(AppIcons.camera),
                      AppText(
                        'Chụp thêm',
                        size: AppTextSize.caption,
                        strong: true,
                        align: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : AppNumberedPhotoTile(
                  photo: AppPhoto(
                    bytes: shots[index].bytes,
                    label: 'Ảnh ${index + 1}',
                  ),
                  number: '${index + 1}',
                  ok: true,
                  action: AppIconButton(
                    icon: AppIcons.delete,
                    label: 'Bỏ ảnh ${index + 1}',
                    color: c.onBrand,
                    onPressed: idle
                        ? () => _onRemove(context, video: false, index: index)
                        : null,
                  ),
                ),
        ),
        if (videos.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s2),
            child: AppText(
              'Video (${videos.length}/${ContractorCaptureController.maxVideos})',
              strong: true,
            ),
          ),
          for (var k = 0; k < videos.length; k++)
            Row(
              spacing: AppSpace.s3,
              children: [
                const AppIconBox(AppIcons.video),
                Expanded(
                  child: AppText(
                    'Video ${k + 1} · ${formatMegabytes(videos[k].bytes.length)}',
                  ),
                ),
                AppIconButton(
                  icon: AppIcons.delete,
                  label: 'Bỏ video ${k + 1}',
                  onPressed: idle
                      ? () => _onRemove(context, video: true, index: k)
                      : null,
                ),
              ],
            ),
        ],
      ],
    );
  }
}
