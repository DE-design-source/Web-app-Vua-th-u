import 'dart:async';

import 'package:buildmap/core/device/voice_recorder.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

enum _Phase { idle, recording, working, review }

/// Ghi âm ghi chú thẩm định: ghi, AI chép lời, sửa lại, bấm OK để thêm vào ghi chú.
class AppraisalVoiceNote extends StatefulWidget {
  const AppraisalVoiceNote({
    super.key,
    required this.recorder,
    required this.transcribe,
    required this.onAccept,
    this.enabled = true,
  });

  final VoiceRecorder recorder;
  final Future<String> Function(VoiceClip clip) transcribe;
  final ValueChanged<String> onAccept;
  final bool enabled;

  /// Tự dừng sau 5 phút, như bản web.
  static const int maxSeconds = 300;

  @override
  State<AppraisalVoiceNote> createState() => _AppraisalVoiceNoteState();
}

class _AppraisalVoiceNoteState extends State<AppraisalVoiceNote> {
  final TextEditingController _text = TextEditingController();
  _Phase _phase = _Phase.idle;
  Timer? _ticker;
  int _seconds = 0;

  @override
  void dispose() {
    _ticker?.cancel();
    if (_phase == _Phase.recording) unawaited(widget.recorder.cancel());
    _text.dispose();
    super.dispose();
  }

  Future<void> _onStart() async {
    try {
      await widget.recorder.start();
    } on VoiceRecorderException catch (e) {
      if (mounted) showAppError(context, _failureText(e.failure));
      return;
    }
    if (!mounted) {
      unawaited(widget.recorder.cancel());
      return;
    }
    setState(() {
      _phase = _Phase.recording;
      _seconds = 0;
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _seconds++);
      if (_seconds >= AppraisalVoiceNote.maxSeconds) unawaited(_onStop());
    });
  }

  Future<void> _onStop() async {
    if (_phase != _Phase.recording) return;
    _ticker?.cancel();
    setState(() => _phase = _Phase.working);
    String? error;
    var text = '';
    try {
      text = await widget.transcribe(await widget.recorder.stop());
      if (text.isEmpty) error = 'Không nghe thấy lời nói.';
    } on VoiceRecorderException catch (e) {
      error = _failureText(e.failure);
    } on ApiException catch (e) {
      error = e.message;
    }
    if (!mounted) return;
    if (error != null) {
      showAppError(context, error);
      setState(() => _phase = _Phase.idle);
      return;
    }
    _text.text = text;
    setState(() => _phase = _Phase.review);
  }

  void _onCancel() {
    _text.clear();
    setState(() => _phase = _Phase.idle);
  }

  void _onOk() {
    final text = _text.text.trim();
    if (text.isNotEmpty) widget.onAccept(text);
    _onCancel();
  }

  String _failureText(VoiceFailure failure) => switch (failure) {
    VoiceFailure.denied =>
      'Chưa được dùng micro. Cho phép micro cho ứng dụng rồi thử lại.',
    VoiceFailure.unsupported => 'Máy này không ghi âm được.',
    VoiceFailure.failed => 'Ghi âm bị lỗi, thử lại.',
  };

  String get _clock {
    final s = _seconds % 60;
    return '${_seconds ~/ 60}:${s < 10 ? '0$s' : '$s'}';
  }

  @override
  Widget build(BuildContext context) => switch (_phase) {
    _Phase.idle => Align(
      alignment: Alignment.centerLeft,
      child: AppButton(
        label: 'Ghi âm',
        icon: AppIcons.mic,
        variant: AppButtonVariant.secondary,
        compact: true,
        expand: false,
        onPressed: widget.enabled ? () => unawaited(_onStart()) : null,
      ),
    ),
    _Phase.recording => Row(
      spacing: AppSpace.s3,
      children: [
        AppButton(
          label: 'Dừng',
          icon: AppIcons.stop,
          variant: AppButtonVariant.danger,
          compact: true,
          expand: false,
          onPressed: () => unawaited(_onStop()),
        ),
        Expanded(
          child: AppText(
            'Đang ghi $_clock',
            size: AppTextSize.small,
            tone: AppTone.danger,
            strong: true,
          ),
        ),
      ],
    ),
    _Phase.working => const Align(
      alignment: Alignment.centerLeft,
      child: AppButton(
        label: 'AI đang chép lời…',
        variant: AppButtonVariant.secondary,
        compact: true,
        expand: false,
        loading: true,
        onPressed: null,
      ),
    ),
    _Phase.review => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        AppTextField(
          label: 'Lời AI chép (sửa được)',
          controller: _text,
          maxLines: 4,
          keyboardType: TextInputType.multiline,
        ),
        Row(
          spacing: AppSpace.s2,
          children: [
            Expanded(
              child: AppButton(
                label: 'Huỷ',
                variant: AppButtonVariant.secondary,
                compact: true,
                onPressed: _onCancel,
              ),
            ),
            Expanded(
              child: AppButton(
                label: 'OK',
                variant: AppButtonVariant.brand,
                compact: true,
                onPressed: _onOk,
              ),
            ),
          ],
        ),
      ],
    ),
  };
}

/// Thêm [text] vào cuối ghi chú [current] trên dòng mới, cắt ở [max] ký tự.
String appendVoiceText(String current, String text, int max) {
  final head = current.trimRight();
  final next = head.isEmpty ? text : '$head\n$text';
  return next.length > max ? next.substring(0, max) : next;
}
