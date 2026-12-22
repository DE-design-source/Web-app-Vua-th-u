import 'dart:async';

import 'package:buildmap/core/device/voice_recorder.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/appraisal/appraisal_detail_controller.dart';
import 'package:buildmap/features/appraisal/appraisal_model.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_score_table.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_tips.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_voice_note.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khung "Thẩm định công trình" trên trang chi tiết hồ sơ (chỉ thẩm định viên), như bản web.
/// Không tải được phiếu (403, 404, mất mạng) thì ẩn, không ảnh hưởng trang hồ sơ.
class AppraisalPanel extends StatefulWidget {
  const AppraisalPanel({
    super.key,
    required this.repository,
    required this.houseId,
    this.recorder,
    this.tipsGood = const [],
    this.tipsCare = const [],
  });

  final AppraisalRepository repository;
  final int houseId;

  /// Câu mẫu ghi chú (cấu hình máy chủ, slide 31).
  final List<String> tipsGood;
  final List<String> tipsCare;

  /// Bộ ghi âm cho ghi chú; mặc định dùng micro của máy.
  final VoiceRecorder? recorder;

  @override
  State<AppraisalPanel> createState() => _AppraisalPanelState();
}

class _AppraisalPanelState extends State<AppraisalPanel> {
  late final AppraisalDetailController _controller = AppraisalDetailController(
    widget.repository,
    widget.houseId,
  );
  final TextEditingController _note = TextEditingController();
  late final VoiceRecorder _recorder =
      widget.recorder ?? platformVoiceRecorder();
  bool _noteReady = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_fillNote);
    unawaited(_controller.loadAppraisal());
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_fillNote)
      ..dispose();
    _note.dispose();
    super.dispose();
  }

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

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final controller = _controller;
      final sheet = controller.appraisal;
      if (sheet == null) return const SizedBox.shrink();
      final done = controller.scores.length;
      return AppCard(
        title: 'Thẩm định công trình',
        trailing: AppPill(
          'Đã chấm $done/${sheet.applicable.length}',
          tone: done == 0 ? AppStatusTone.draft : AppStatusTone.ok,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s3,
          children: [
            AppText(
              'Chấm từ 1 đến ${sheet.maxStars} sao cho từng tiêu chí',
              size: AppTextSize.small,
              tone: AppTone.muted,
            ),
            for (final (i, c) in sheet.criteria.indexed)
              AppraisalCriterionRow(
                number: i + 1,
                criterion: c,
                maxStars: sheet.maxStars,
                value: controller.scores[c.key] ?? 0,
                onRate: controller.saving ? null : controller.rate,
                notApplicable: sheet.na.contains(c.key),
              ),
            AppTextField(
              label: 'Ghi chú thẩm định',
              controller: _note,
              placeholder:
                  'Nhận xét thêm về công trình: điểm tốt, lỗi cần lưu ý, '
                  'đề xuất cho nhà thầu…',
              maxLines: 4,
              maxLength: AppraisalModel.maxNote,
              keyboardType: TextInputType.multiline,
              enabled: !controller.saving,
              onChanged: controller.setNote,
            ),
            AppraisalTips(
              good: widget.tipsGood,
              care: widget.tipsCare,
              onPick: controller.saving ? null : _onTip,
            ),
            AppraisalVoiceNote(
              recorder: _recorder,
              transcribe: (clip) =>
                  widget.repository.transcribe(clip.bytes, clip.mime),
              onAccept: _onVoiceText,
              enabled: !controller.saving,
            ),
            AppText('Điểm trung bình: ${controller.score}', strong: true),
            AppButton(
              label: controller.isSaved ? 'Đã lưu thẩm định' : 'Lưu thẩm định',
              icon: controller.isSaved ? AppIcons.check : null,
              variant: controller.isSaved
                  ? AppButtonVariant.success
                  : AppButtonVariant.brand,
              loading: controller.saving,
              onPressed: controller.saving ? null : () => unawaited(_onSave()),
            ),
          ],
        ),
      );
    },
  );
}
