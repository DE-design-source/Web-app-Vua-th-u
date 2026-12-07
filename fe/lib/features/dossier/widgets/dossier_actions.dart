import 'package:buildmap/core/theme/app_tokens.dart';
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
    required this.error,
    required this.busy,
    required this.onSave,
    required this.onSubmit,
  });

  final int missing;
  final String error;

  /// Việc đang chạy của controller; rỗng là rảnh.
  final String busy;
  final VoidCallback onSave;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final idle = busy.isEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        if (error.isNotEmpty) AppAlert(error, tone: AppStatusTone.bad),
        if (missing > 0)
          Row(
            spacing: AppSpace.s2,
            children: [
              Icon(
                AppIcons.warning,
                size: AppSize.icon,
                color: toneColor(context, AppTone.warning),
              ),
              Expanded(
                child: AppText(
                  'Còn $missing mục cần bổ sung',
                  tone: AppTone.warning,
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
                label: 'Gửi duyệt',
                icon: AppIcons.send,
                loading: busy == 'submit',
                onPressed: idle ? onSubmit : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
