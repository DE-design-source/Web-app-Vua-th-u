import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Nhãn đánh giá theo thứ tự điểm 1, 2, 3 của máy chủ.
const List<String> supportRatings = ['Chưa', 'Tạm được', 'Rất tốt'];

/// Đánh giá khi câu hỏi đã đóng (luồng 5).
class SupportRating extends StatefulWidget {
  const SupportRating({
    super.key,
    required this.busy,
    required this.onRate,
    required this.onReopen,
  });

  final bool busy;
  final void Function(int rating, String note) onRate;
  final VoidCallback onReopen;

  @override
  State<SupportRating> createState() => _SupportRatingState();
}

class _SupportRatingState extends State<SupportRating> {
  final TextEditingController _note = TextEditingController();
  String _choice = '';

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _onSend() {
    final rating = supportRatings.indexOf(_choice) + 1;
    if (rating > 0) widget.onRate(rating, _note.text);
  }

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        const AppText(
          'Đã giải quyết xong',
          size: AppTextSize.large,
          bold: true,
        ),
        AppChoiceList(
          label: 'Câu trả lời có giúp được bạn không?',
          options: supportRatings,
          value: _choice,
          enabled: !widget.busy,
          onChanged: (v) => setState(() => _choice = v),
        ),
        AppTextField(
          label: 'Góp ý thêm (không bắt buộc)',
          controller: _note,
          maxLines: 3,
          enabled: !widget.busy,
        ),
        AppButton(
          label: 'Gửi đánh giá',
          loading: widget.busy,
          onPressed: _choice.isEmpty || widget.busy ? null : _onSend,
        ),
        AppButton(
          label: 'Vẫn chưa xong, mở lại câu hỏi',
          variant: AppButtonVariant.ghost,
          onPressed: widget.busy ? null : widget.onReopen,
        ),
      ],
    ),
  );
}
