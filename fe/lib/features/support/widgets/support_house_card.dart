import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Nhãn trạng thái hồ sơ theo mã máy chủ (`cho_duyet` → nhãn CTV trong cấu hình).
typedef SupportStatusLabel = String Function(String apiStatus);

/// Thẻ hồ sơ: "HS-01176 · Đang chờ duyệt" và địa chỉ; dùng trong chat và khi chọn hồ sơ.
class SupportHouseCard extends StatelessWidget {
  const SupportHouseCard({
    super.key,
    required this.house,
    required this.statusLabel,
    this.selected = false,
    this.onTap,
    this.showPhotos = true,
  });

  final SupportHouse house;
  final SupportStatusLabel statusLabel;
  final bool selected;
  final VoidCallback? onTap;

  /// "· 5 ảnh" sau địa chỉ (thẻ trong chat).
  final bool showPhotos;

  @override
  Widget build(BuildContext context) {
    final address = house.address.isEmpty ? '' : house.address;
    final photos = showPhotos ? '${house.photos} ảnh' : '';
    final line = [address, photos].where((s) => s.isNotEmpty).join(' · ');
    return AppCard(
      selected: selected,
      onTap: onTap,
      child: Row(
        spacing: AppSpace.s3,
        children: [
          const AppIconBox(AppIcons.dossier),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  '${house.code} · ${statusLabel(house.status)}',
                  strong: true,
                  maxLines: 1,
                ),
                if (line.isNotEmpty)
                  AppText(
                    line,
                    size: AppTextSize.small,
                    tone: AppTone.muted,
                    maxLines: 2,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
