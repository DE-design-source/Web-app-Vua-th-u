import 'dart:async';

import 'package:buildmap/core/device/voice_recorder.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/appraisal/appraisal_detail_controller.dart';
import 'package:buildmap/features/appraisal/appraisal_model.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_card.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_photo_sections.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_score_table.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_tips.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_voice_note.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Chấm một công trình: ảnh, thông tin, 9 tiêu chí × 1–4 sao, ghi chú, nút Lưu.
/// Đóng trang trả `true` khi đã lưu phiếu, để danh sách gắn nhãn "Đã chấm".
class AppraisalPage extends StatefulWidget {
  const AppraisalPage({
    super.key,
    required this.controller,
    required this.repository,
    this.recorder,
    this.tipsGood = const [],
    this.tipsCare = const [],
    this.capture,
  });

  final AppraisalDetailController controller;
  final AppraisalRepository repository;

  /// Câu mẫu ghi chú (cấu hình máy chủ, slide 31).
  final List<String> tipsGood;
  final List<String> tipsCare;

  /// Bộ ghi âm cho ghi chú; mặc định dùng micro của máy.
  final VoiceRecorder? recorder;

  /// Mở màn chụp ảnh thẩm định cho công trình [id], xong thì quay lại; null thì không có nút chụp.
  final Future<void> Function(BuildContext context, int id)? capture;

  @override
  State<AppraisalPage> createState() => _AppraisalPageState();
}

class _AppraisalPageState extends State<AppraisalPage> {
  final TextEditingController _note = TextEditingController();
  late final VoiceRecorder _recorder =
      widget.recorder ?? platformVoiceRecorder();
  bool _noteReady = false;

  AppraisalDetailController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_fillNote);
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_fillNote)
      ..dispose();
    _note.dispose();
    super.dispose();
  }

  /// Ghi chú đã lưu chỉ điền một lần, khi phiếu tải xong.
  void _fillNote() {
    if (_noteReady || _controller.appraisal == null) return;
    _noteReady = true;
    _note.text = _controller.note;
  }

  void _onVoiceText(String text) {
    final next = appendVoiceText(_note.text, text, AppraisalModel.maxNote);
    _note.text = next;
    _controller.setNote(next);
  }

  void _onTip(String tip) {
    final next = appendTip(_note.text, tip, AppraisalModel.maxNote);
    _note.text = next;
    _controller.setNote(next);
  }

  Future<void> _onSave() async {
    FocusScope.of(context).unfocus();
    final message = await _controller.save();
    if (!mounted) return;
    if (message != null) {
      showAppSuccess(context, message);
    } else if (_controller.error.isNotEmpty) {
      showAppError(context, _controller.error);
    }
  }

  Future<void> _onCapture(Future<void> Function(BuildContext, int) go) async {
    await go(context, _controller.id);
    if (!mounted) return;
    final problem = await _controller.reloadPhotos();
    if (mounted && problem.isNotEmpty) showAppError(context, problem);
  }

  Future<void> _onLeave() async {
    if (_controller.saving) return;
    if (_controller.isDirty) {
      final leave = await showAppConfirmDialog(
        context,
        title: 'Thoát khi chưa lưu?',
        message: 'Điểm và ghi chú vừa sửa sẽ mất.',
        confirmLabel: 'Thoát',
      );
      if (!leave || !mounted) return;
    }
    Navigator.pop(context, _controller.saved);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) => PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_onLeave());
      },
      child: AppPage(
        title: 'Thẩm định',
        subtitle: _controller.project?.project.code,
        body: _body(),
        bottom: _controller.appraisal == null
            ? null
            : AppButton(
                label: _controller.isSaved
                    ? 'Đã lưu thẩm định'
                    : 'Lưu thẩm định',
                icon: _controller.isSaved ? AppIcons.check : null,
                variant: _controller.isSaved
                    ? AppButtonVariant.success
                    : AppButtonVariant.primary,
                loading: _controller.saving,
                onPressed: _controller.saving
                    ? null
                    : () => unawaited(_onSave()),
              ),
      ),
    ),
  );

  Widget _body() {
    final controller = _controller;
    final detail = controller.project;
    final sheet = controller.appraisal;
    if (controller.loading && (detail == null || sheet == null)) {
      return const AppLoading();
    }
    if (controller.notFound) {
      return AppEmptyState(
        title: 'Không tìm thấy công trình',
        message: controller.loadError,
        actionLabel: 'Quay lại',
        onAction: () => unawaited(_onLeave()),
      );
    }
    if (detail == null || sheet == null) {
      return AppEmptyState.error(
        controller.loadError.isEmpty
            ? 'Có lỗi xảy ra, thử lại sau.'
            : controller.loadError,
        onRetry: () => unawaited(controller.load()),
      );
    }
    final updatedAt = sheet.updatedAt;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        AppSpace.s5,
        AppSpace.s4,
        AppSpace.s8,
      ),
      children: [
        AppCard(child: AppraisalProjectInfo(project: detail.project)),
        const SizedBox(height: AppSpace.s6),
        AppraisalPhotoSections(
          detail: detail,
          repository: widget.repository,
          onCapture: switch (widget.capture) {
            final capture? when !controller.saving => () => unawaited(
              _onCapture(capture),
            ),
            _ => null,
          },
        ),
        const SizedBox(height: AppSpace.s6),
        AppraisalScoreTable(
          criteria: sheet.criteria,
          maxStars: sheet.maxStars,
          scores: controller.scores,
          score: controller.score,
          onRate: controller.saving ? null : controller.rate,
          na: sheet.na,
        ),
        const SizedBox(height: AppSpace.s6),
        AppTextField(
          label: 'Ghi chú',
          controller: _note,
          placeholder: 'Nhận xét thêm về công trình (không bắt buộc)',
          hint: 'Tối đa ${AppraisalModel.maxNote} ký tự',
          maxLines: 4,
          maxLength: AppraisalModel.maxNote,
          keyboardType: TextInputType.multiline,
          enabled: !controller.saving,
          onChanged: controller.setNote,
        ),
        const SizedBox(height: AppSpace.s2),
        AppraisalTips(
          good: widget.tipsGood,
          care: widget.tipsCare,
          onPick: controller.saving ? null : _onTip,
        ),
        const SizedBox(height: AppSpace.s2),
        AppraisalVoiceNote(
          recorder: _recorder,
          transcribe: (clip) =>
              widget.repository.transcribe(clip.bytes, clip.mime),
          onAccept: _onVoiceText,
          enabled: !controller.saving,
        ),
        if (updatedAt != null) ...[
          const SizedBox(height: AppSpace.s3),
          AppText(
            'Lưu lần cuối lúc ${formatDateTime(updatedAt)}',
            size: AppTextSize.small,
            tone: AppTone.muted,
          ),
        ],
      ],
    );
  }
}
