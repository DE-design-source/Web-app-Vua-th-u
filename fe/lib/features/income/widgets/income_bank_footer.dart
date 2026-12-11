import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_money_card.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

const String _bankChangeNote =
    'Muốn đổi tài khoản nhận tiền, liên hệ admin Vua Thầu để đổi giúp. '
    'App không cho tự đổi để tránh người khác đổi sang tài khoản của họ.';

/// Phần "Chuyển khoản về" dưới thẻ tiền.
class IncomeBankFooter extends StatelessWidget {
  const IncomeBankFooter({
    super.key,
    required this.bank,
    required this.onAdd,
    this.userBank = '',
  });

  final BankModel? bank;

  /// Tài khoản cũ lưu dạng chữ tự do, khi chưa nhập theo 3 ô.
  final String userBank;
  final VoidCallback onAdd;

  Future<void> _onEdit(BuildContext context) => showAppBottomSheet<void>(
    context,
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        const AppText(
          'Đổi tài khoản nhận tiền',
          size: AppTextSize.title,
          bold: true,
        ),
        const AppText(_bankChangeNote, tone: AppTone.muted),
        AppButton(
          label: 'Đã hiểu',
          variant: AppButtonVariant.secondary,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final b = bank;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        Divider(height: 1, color: AppColors.of(context).border),
        Row(
          children: [
            const Expanded(
              child: AppText(
                'Chuyển khoản về',
                size: AppTextSize.caption,
                strong: true,
              ),
            ),
            AppLinkButton(
              label: b == null ? 'Thêm' : 'Sửa',
              onPressed: b == null ? onAdd : () => _onEdit(context),
            ),
          ],
        ),
        if (b == null) ...[
          const AppText('Chưa có tài khoản nhận tiền', strong: true),
          AppText(
            userBank.isNotEmpty
                ? 'Đang lưu: “$userBank”. Nhập lại theo 3 ô để kế toán '
                      'chuyển nhanh, đúng.'
                : 'Thêm để kế toán chuyển tiền cho bạn.',
            size: AppTextSize.small,
            tone: AppTone.muted,
          ),
        ] else
          AppCellGrid(
            cells: [
              AppCell('Ngân hàng', b.name),
              AppCell('Số tài khoản', b.number),
              AppCell('Chủ tài khoản', b.owner),
            ],
          ),
      ],
    );
  }
}
