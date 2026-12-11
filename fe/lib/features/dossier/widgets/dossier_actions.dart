import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thanh dưới trang chi tiết: số mục còn thiếu, lỗi, Lưu nháp và Gửi duyệt.
class DossierActions extends StatelessWidget {
  const DossierActions({
    super.key,
    required this.missing,
    required this.amount,
    required this.error,
    required this.busy,
    required this.onSave,
    required this.onSubmit,
    this.reading = false,
    this.resubmit = false,
  });

  final int missing;

  /// Tiền dự kiến khi đã đủ điều kiện.
  final int amount;

  /// AI đang đọc ảnh: chưa gửi duyệt được.
  final bool reading;

  /// Hồ sơ bị trả lại: nút là "Gửi duyệt lại".
  final bool resubmit;
  final String error;

  /// Việc đang chạy của controller; rỗng là rảnh.
  final String busy;
  final VoidCallback onSave;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final idle = busy.isEmpty;
    final ready = missing == 0 && !reading;
    final tone = ready ? AppTone.success : AppTone.warning;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        if (error.isNotEmpty) AppAlert(error, tone: AppStatusTone.bad),
        Row(
          spacing: AppSpace.s2,
          children: [
            if (reading)
              const SizedBox.square(
                dimension: AppSize.icon,
                child: CircularProgressIndicator(),
              )
            else
              Icon(
                ready ? AppIcons.done : AppIcons.warning,
                size: AppSize.icon,
                color: toneColor(context, tone),
              ),
            Expanded(
              child: AppText(
                reading
                    ? 'AI đang kiểm tra ảnh…'
                    : missing > 0
                    ? 'Còn $missing mục cần bổ sung'
                    : 'Đủ điều kiện · ${formatMoney(amount)}',
                tone: tone,
                strong: true,
              ),
            ),
          ],
        ),
        Row(
          spacing: AppSpace.s2,
          children: [
            AppButton(
              label: 'Lưu nháp',
              variant: AppButtonVariant.secondary,
              expand: false,
              loading: busy == 'save',
              onPressed: idle ? onSave : null,
            ),
            Expanded(
              child: AppButton(
                label: resubmit ? 'Gửi duyệt lại' : 'Gửi duyệt',
                icon: AppIcons.send,
                loading: busy == 'submit',
                onPressed: idle && !reading ? onSubmit : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
