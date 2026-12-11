import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// "Quy tắc nghiệm thu": mở ra các dòng giải thích, số lấy từ cấu hình.
class AccountRulesTile extends StatelessWidget {
  const AccountRulesTile({super.key, required this.config});

  final AppConfigModel? config;

  @override
  Widget build(BuildContext context) {
    final c = config;
    return AppExpandTile(
      icon: AppIcons.rules,
      title: 'Quy tắc nghiệm thu',
      subtitle: 'Ảnh đạt, tiền hồ sơ, thanh toán',
      child: c == null
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s4,
              children: [
                _RuleLine(
                  icon: AppIcons.image,
                  text:
                      'Mỗi căn nhà: ${c.minPhotos} ảnh đạt = '
                      '${formatMoney(c.priceMin)}, từ ${c.minPhotos + 1} ảnh = '
                      '${formatMoney(c.priceMore)}. Dưới ${c.minPhotos} ảnh '
                      'không gửi được.${c.videoBonus > 0 ? ' Có video công '
                                'trình được cộng thêm '
                                '${formatMoney(c.videoBonus)}.' : ''}',
                ),
                _RuleLine(
                  icon: AppIcons.clock,
                  text:
                      'Ảnh chụp trong ${c.maxAgeDays} ngày, có giờ và vị trí, '
                      'thấy rõ công trình đang xây.',
                ),
                const _RuleLine(
                  icon: AppIcons.sparkle,
                  text:
                      'AI kiểm tra từng ảnh ngay khi tải lên và báo lỗi để '
                      'bạn sửa trước khi gửi.',
                ),
                const _RuleLine(
                  icon: AppIcons.shield,
                  text:
                      'Admin duyệt hồ sơ. Ảnh trùng hoặc nhà đã nộp sẽ bị '
                      'từ chối.',
                ),
                _RuleLine(
                  icon: AppIcons.income,
                  text:
                      'Kế toán chuyển khoản gộp khi bạn có từ ${c.payMin} '
                      'hồ sơ đã duyệt.',
                ),
              ],
            ),
    );
  }
}

class _RuleLine extends StatelessWidget {
  const _RuleLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpace.s3,
    children: [
      AppIconBox(icon),
      Expanded(child: AppText(text)),
    ],
  );
}
