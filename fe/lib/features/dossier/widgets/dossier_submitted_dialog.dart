import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Gửi duyệt xong: hộp báo rõ giữa màn, chờ người dùng bấm (snackbar dễ bị thanh dưới che, góp ý 15/12/2026).
Future<void> showDossierSubmitted(BuildContext context, String code) =>
    showAppDialog<void>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s3,
        children: [
          const AppIconBox(AppIcons.check, highlighted: true),
          const AppText(
            'Gửi duyệt thành công',
            size: AppTextSize.large,
            strong: true,
          ),
          AppText(
            code.isEmpty
                ? 'Hồ sơ đã gửi cho Vua Thầu duyệt.'
                : 'Hồ sơ $code đã gửi cho Vua Thầu duyệt.',
            tone: AppTone.muted,
          ),
          const AppText(
            'Bạn có thể sửa, bổ sung ảnh trong 1 tiếng.',
            tone: AppTone.muted,
          ),
          AppButton(label: 'Đã hiểu', onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
