import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:material_ui/material_ui.dart';

/// SĐT chưa có tài khoản nhà thầu, hoặc đã đăng ký và đang chờ Vua Thầu xác minh.
class ContractorNote extends StatelessWidget {
  const ContractorNote({
    super.key,
    required this.pending,
    required this.onRegister,
    this.onLarkForm,
  });

  final bool pending;

  /// Mở trang đăng ký nhà thầu trong app.
  final VoidCallback onRegister;

  /// null: máy chủ chưa cấu hình form Lark (`nt_form`) thì ẩn link.
  final VoidCallback? onLarkForm;

  @override
  Widget build(BuildContext context) {
    final lark = onLarkForm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        AppCallout(
          icon: pending ? AppIcons.clock : AppIcons.info,
          title: pending
              ? 'Vua Thầu đang xác minh hồ sơ nhà thầu của bạn.'
              : 'Số này chưa có tài khoản nhà thầu.',
          message: pending
              ? 'Đã nhận đăng ký của số này. Xác minh xong, tài khoản tự có, '
                    'bạn nhập lại số này để vào.'
              : 'Đăng ký nhà thầu, Vua Thầu xác minh xong là tài khoản tự có '
                    'theo số điện thoại này.',
        ),
        if (!pending) ...[
          AppButton(
            label: 'Đăng ký nhà thầu trong app',
            variant: AppButtonVariant.accent,
            icon: AppIcons.next,
            onPressed: onRegister,
          ),
          if (lark != null)
            AppButton(
              label: 'Hoặc điền form đăng ký nhà thầu (Lark)',
              variant: AppButtonVariant.ghost,
              onPressed: lark,
            ),
        ],
      ],
    );
  }
}
