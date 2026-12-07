import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/feedback/feedback_repository.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Hỏi 1 đến 5 sao và góp ý; trả về true khi đã gửi.
class FeedbackSheet extends StatefulWidget {
  const FeedbackSheet({super.key, required this.repository});

  final FeedbackRepository repository;

  @override
  State<FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<FeedbackSheet> {
  final TextEditingController _comment = TextEditingController();
  int _stars = 0;
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _onSend() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await widget.repository.send(
        stars: _stars,
        comment: _comment.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        const AppText(
          'Bạn thấy ứng dụng thế nào?',
          size: AppTextSize.title,
          bold: true,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var star = 1; star <= 5; star++)
              AppIconButton(
                icon: star <= _stars ? AppIcons.star : AppIcons.starEmpty,
                label: '$star sao',
                color: c.accent,
                onPressed: _busy ? null : () => setState(() => _stars = star),
              ),
          ],
        ),
        AppTextField(
          label: 'Góp ý (không bắt buộc)',
          controller: _comment,
          maxLines: 4,
          maxLength: 2000,
          enabled: !_busy,
        ),
        if (_error.isNotEmpty) AppAlert(_error, tone: AppStatusTone.bad),
        AppButton(
          label: 'Gửi đánh giá',
          loading: _busy,
          onPressed: _stars == 0 ? null : _onSend,
        ),
      ],
    );
  }
}
