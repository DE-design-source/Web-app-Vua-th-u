import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/widgets/dossier_facts.dart';
import 'package:buildmap/features/dossier/widgets/dossier_form.dart';
import 'package:buildmap/features/dossier/widgets/dossier_header.dart';
import 'package:buildmap/features/dossier/widgets/dossier_media.dart';
import 'package:buildmap/features/dossier/widgets/dossier_progress.dart';
import 'package:buildmap/features/dossier/widgets/dossier_review.dart';
import 'package:buildmap/features/dossier/widgets/dossier_stage.dart';
import 'package:buildmap/features/dossier/widgets/dossier_status_note.dart';
import 'package:buildmap/features/dossier/widgets/dossier_videos.dart';
import 'package:buildmap/features/dossier/widgets/photo_viewer.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_section.dart';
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
    required this.onPickVideo,
    required this.onPlay,
  });

  final DossierDetailController controller;
  final DossierDetailModel detail;
  final DossierFormState form;
  final AppConfigModel config;
  final VoidCallback onAddPhotos;
  final VoidCallback onRecordVideo;
  final VoidCallback onPickVideo;
  final void Function(DossierVideoModel video) onPlay;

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
      :onRecordVideo,
      :onPickVideo,
      :onPlay,
    ) = body;
    final editable = detail.editable;
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          if (controller.loadError.isNotEmpty)
            DossierReloadError(
              message: controller.loadError,
              onRetry: controller.load,
            ),
          DossierHeader(detail: detail, config: config, stage: stage),
          if (DossierStatusNote.shown(detail)) DossierStatusNote(detail),
          if (detail.duplicateWarning.isNotEmpty)
            AppAlert(detail.duplicateWarning),
          if (detail.photos.isNotEmpty)
            DossierGallery(controller: controller, detail: detail),
          DossierPhotos(
            controller: controller,
            detail: detail,
            maxPhotos: config.maxPhotos,
            onAdd: onAddPhotos,
          ),
          if (editable || detail.videos.isNotEmpty)
            DossierVideos(
              controller: controller,
              detail: detail,
              maxVideos: config.maxVideos,
              videoBonus: config.videoBonus,
              onRecord: onRecordVideo,
              onPick: onPickVideo,
              onPlay: onPlay,
            ),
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
          DossierEstimate(detail: detail, config: config),
          if (detail.steps.isNotEmpty) DossierSteps(detail.steps),
          const AppSectionHeader('THÔNG TIN CÔNG TRÌNH', small: true),
          if (editable)
            DossierForm(
              state: form,
              stages: config.stages,
              errors: _errors(controller.fieldErrors, detail.badFields),
              enabled: controller.busy.isEmpty,
              aiFields: detail.aiFields,
            )
          else
            DossierFacts(detail),
          if (detail.logs.isNotEmpty) DossierLogs(detail.logs),
        ],
      ),
    );
  }

  /// Lỗi máy chủ trả khi lưu, cộng ô sai dạng (`bad_fields`) như app cũ.
  static Map<String, String> _errors(
    Map<String, String> saved,
    Set<String> bad,
  ) => {
    for (final key in bad)
      key: 'Số điện thoại chưa đúng: 10 số, bắt đầu bằng 0.',
    ...saved,
  };
}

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
