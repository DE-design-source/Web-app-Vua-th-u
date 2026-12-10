import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_logo_controller.dart';
import 'package:buildmap/features/contractor/widgets/account_switch_tile.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Kích thước logo (thanh kéo Nhỏ / Vừa / Lớn) và nhãn "Vua Thầu xác minh".
class AccountLogoSizeCard extends StatelessWidget {
  const AccountLogoSizeCard({
    super.key,
    required this.size,
    required this.sizeLabel,
    required this.badge,
    required this.onSize,
    required this.onBadge,
  });

  final int size;
  final String sizeLabel;
  final bool badge;
  final ValueChanged<int> onSize;
  final ValueChanged<bool> onBadge;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Row(
            children: [
              const Expanded(child: AppText('Kích thước', strong: true)),
              AppText(sizeLabel, tone: AppTone.muted, strong: true),
            ],
          ),
          Slider(
            value: size.toDouble(),
            min: ntLogoSizes.first.$1.toDouble(),
            max: ntLogoSizes.last.$1.toDouble(),
            divisions: ntLogoSizes.length - 1,
            label: sizeLabel,
            semanticFormatterCallback: (_) => sizeLabel,
            activeColor: c.primary,
            inactiveColor: c.border,
            thumbColor: c.surface,
            onChanged: (v) => onSize(v.round()),
          ),
          AccountSwitchTile(
            title: 'Giữ nhãn "Vua Thầu xác minh"',
            subtitle: 'Chủ nhà tin ảnh hơn khi thấy nhãn này',
            value: badge,
            onChanged: onBadge,
          ),
        ],
      ),
    );
  }
}
