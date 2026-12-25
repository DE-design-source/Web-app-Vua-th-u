import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_kinds.dart';
import 'package:buildmap/features/dossier/widgets/dossier_form.dart';
import 'package:buildmap/features/dossier/widgets/dossier_header.dart';
import 'package:buildmap/features/dossier/widgets/dossier_media.dart';
import 'package:buildmap/features/dossier/widgets/dossier_photo_edit.dart';
import 'package:buildmap/features/dossier/widgets/dossier_price_dialog.dart';
import 'package:buildmap/features/dossier/widgets/dossier_progress.dart';
import 'package:buildmap/features/dossier/widgets/dossier_review.dart';
import 'package:buildmap/features/dossier/widgets/dossier_stage.dart';
import 'package:buildmap/features/dossier/widgets/dossier_videos.dart';
import 'package:buildmap/features/dossier/widgets/photo_viewer.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

class DossierDetailBody extends StatelessWidget {
  const DossierDetailBody({
    super.key,
    required this.controller,
    required this.detail,
    required this.form,
    required this.config,
    required this.onAddPhotos,
    required this.onRecordVideo,
    required this.onPlay,
    required this.onShare,
    this.extra,
  });

  final DossierDetailController controller;
  final DossierDetailModel detail;
  final DossierFormState form;
  final AppConfigModel config;
  final VoidCallback onAddPhotos;
  final VoidCallback onShare;
  final VoidCallback onRecordVideo;
  final void Function(DossierVideoModel video) onPlay;

  /// Khung thêm sau thông tin công trình, trước "Lịch sử" (thẩm định viên); do `app/` dựng.
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: form.stage,
      builder: (context, stage, _) => _DetailContent(body: this, stage: stage),
    );
  }
}

/// [stage] là giai đoạn đang chọn trong biểu mẫu: đầu trang và thẻ tiến độ đổi ngay khi chọn.
class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.body, required this.stage});

  final DossierDetailBody body;
  final String stage;

  @override
  Widget build(BuildContext context) {
    final DossierDetailBody(
      :controller,
      :detail,
      :form,
      :config,
      :onAddPhotos,
      :onShare,
      :onRecordVideo,
      :onPlay,
      :extra,
    ) = body;
    final dossier = detail.dossier;
    final bad = dossier.status == 'rejected' || dossier.status == 'returned';
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s5,
        children: [
          if (controller.loadError.isNotEmpty)
            DossierReloadError(
              message: controller.loadError,
              onRetry: controller.load,
            ),
          DossierHeader(detail: detail, config: config, stage: stage),
          if (dossier.note.isNotEmpty)
            AppAlert(
              dossier.note,
              tone: bad ? AppStatusTone.bad : AppStatusTone.wait,
            ),
          if (_askable.contains(dossier.status))
            AppButton(
              label: 'Hỏi về hồ sơ này',
              icon: AppIcons.chat,
              variant: AppButtonVariant.secondary,
              onPressed: () => unawaited(
                Navigator.pushNamed(
                  context,
                  AppRoutes.supportAsk('ho_so', houseId: dossier.id),
                ),
              ),
            ),
          if (detail.duplicateWarning.isNotEmpty)
            AppAlert(detail.duplicateWarning),
          if (dossier.aiReading && detail.editable)
            const AppAlert(
              'AI đang đọc giờ chụp, địa chỉ và chữ trên ảnh để tự điền '
              'thông tin. Trang tự cập nhật khi đọc xong.',
              tone: AppStatusTone.wait,
            ),
          if (detail.photos.isNotEmpty)
            DossierGallery(controller: controller, detail: detail),
          if (dossier.status == 'pending')
            DossierPhotoEdit(controller: controller),
          DossierPhotos(
            controller: controller,
            detail: detail,
            maxPhotos: config.maxPhotos,
            onAdd: onAddPhotos,
            onShare: onShare,
          ),
          if (controller.mediaEditable || detail.videos.isNotEmpty)
            DossierVideos(
              controller: controller,
              detail: detail,
              maxVideos: config.maxVideos,
              videoBonus: config.videoBonus,
              onRecord: onRecordVideo,
              onPlay: onPlay,
            ),
          if (DossierReview.needed(detail, config.minPhotos))
            DossierReview(detail: detail, minPhotos: config.minPhotos),
          if (config.stages.contains(stage))
            DossierStageTrack(
              stage: stage,
              stages: config.stages,
              onOpenLog: detail.photos.isEmpty
                  ? null
                  : () => showPhotoViewer(
                      context,
                      controller: controller,
                      detail: detail,
                      index: 0,
                    ),
            ),
          DossierEstimate(
            detail: detail,
            config: config,
            onPrice: () => showDossierPrice(
              context,
              code: dossier.code,
              price: controller.price(),
            ),
          ),
          if (detail.steps.isNotEmpty) DossierSteps(detail.steps),
          DossierForm(
            state: form,
            stages: config.stages,
            kinds: dossierKindsFrom(config.kinds),
            errors: controller.fieldErrors,
            enabled: detail.editable && controller.busy.isEmpty,
            aiFields: detail.editable ? detail.aiFields : const {},
          ),
          ?extra,
          if (detail.logs.isNotEmpty) DossierLogs(detail.logs),
        ],
      ),
    );
  }
}

/// Hồ sơ trả lại, bị từ chối, đang chờ duyệt: có nút hỏi Vua Thầu về hồ sơ (chat hỗ trợ).
const Set<String> _askable = {'returned', 'rejected', 'pending'};

/// Tải lại thất bại khi đã có dữ liệu: báo dữ liệu có thể cũ, cho thử lại.
class DossierReloadError extends StatelessWidget {
  const DossierReloadError({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s2,
    children: [
      AppAlert(message, tone: AppStatusTone.bad),
      AppButton(
        label: 'Thử lại',
        icon: AppIcons.refresh,
        variant: AppButtonVariant.secondary,
        onPressed: onRetry,
      ),
    ],
  );
}
