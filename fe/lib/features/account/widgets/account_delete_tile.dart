import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// "Xoá tài khoản": bấm để mở lời giải thích và nút xoá vĩnh viễn, như app cũ.
class AccountDeleteTile extends StatelessWidget {
  const AccountDeleteTile({
    super.key,
    required this.owed,
    required this.onDelete,
  });

  /// Tiền chưa được trả; > 0 thì nhắc sẽ mất số tiền này.
  final int owed;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => AppExpandTile(
    icon: AppIcons.delete,
    title: 'Xoá tài khoản',
    subtitle: 'Xoá vĩnh viễn, không khôi phục được',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        const AppText(
          'Xoá họ tên, số điện thoại, email, tài khoản ngân hàng; không đăng '
          'nhập lại được. Hồ sơ đã nộp và tiền đã trả được giữ dưới tên ẩn '
          'danh để kế toán đối soát.',
        ),
        if (owed > 0)
          AppText(
            'Bạn còn ${formatMoney(owed)} chưa được trả. Xoá tài khoản thì '
            'kế toán không chuyển được số tiền này.',
            tone: AppTone.danger,
            strong: true,
          ),
        AppButton(
          label: 'Xoá vĩnh viễn tài khoản',
          icon: AppIcons.delete,
          variant: AppButtonVariant.danger,
          onPressed: onDelete,
        ),
      ],
    ),
  );
}
