import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Ô "Logo đóng dấu lên ảnh" lúc đăng ký nhà thầu (không bắt buộc).
class ContractorLogoPick extends StatelessWidget {
  const ContractorLogoPick({
    super.key,
    required this.fileName,
    required this.onPick,
    required this.onClear,
  });

  /// Tên file đã chọn; null là chưa chọn.
  final String? fileName;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final name = fileName;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s3,
            children: [
              const AppIconBox(AppIcons.image),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.s1,
                  children: [
                    const AppText(
                      'Logo đóng dấu lên ảnh · không bắt buộc',
                      strong: true,
                    ),
                    AppText(
                      name == null
                          ? 'Chưa có thì app dùng tên công ty dạng chữ'
                          : 'Đã chọn: $name',
                      size: AppTextSize.small,
                      tone: AppTone.muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            spacing: AppSpace.s3,
            children: [
              Expanded(
                child: AppButton(
                  label: name == null ? 'Tải lên' : 'Đổi logo',
                  icon: AppIcons.upload,
                  variant: AppButtonVariant.secondary,
                  onPressed: onPick,
                ),
              ),
              if (name != null)
                Expanded(
                  child: AppButton(
                    label: 'Bỏ logo',
                    variant: AppButtonVariant.ghost,
                    onPressed: onClear,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
