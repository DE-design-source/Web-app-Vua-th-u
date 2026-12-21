import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/dossier/dossier_price_model.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Bấm số tiền hồ sơ: bảng cách tính, giống web admin (slide 5, 19/12/2026).
Future<void> showDossierPrice(
  BuildContext context, {
  required String code,
  required Future<DossierPriceModel> price,
}) {
  // Lỗi tới trước khi bảng kịp dựng: bảng vẫn báo, không thành lỗi chưa bắt.
  price.ignore();
  return showAppDialog<void>(
    context,
    builder: (_) => FutureBuilder(
      future: price,
      builder: (context, snap) {
        if (snap.data case final data?) return _Lines(code: code, price: data);
        if (snap.hasError) {
          final error = snap.error;
          return AppAlert(
            error is ApiException ? error.message : 'Không tải được.',
            tone: AppStatusTone.bad,
          );
        }
        return const AppLoading();
      },
    ),
  );
}

class _Lines extends StatelessWidget {
  const _Lines({required this.code, required this.price});

  final String code;
  final DossierPriceModel price;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpace.s2,
    children: [
      AppText(
        '$code · ${formatMoney(price.total)}',
        size: AppTextSize.large,
        strong: true,
      ),
      for (final line in price.lines)
        _Row(
          line.label,
          '${line.amount > 0 && !line.base ? '+' : ''}'
          '${formatMoney(line.amount)}',
        ),
      Divider(height: AppSpace.s2, color: AppColors.of(context).border),
      _Row('Tổng', formatMoney(price.total), strong: true),
      if (price.pricedAt case final at?)
        AppText(
          'Theo bảng giá Cấu hình áp dụng ngày ${formatDate(at)}',
          size: AppTextSize.small,
          tone: AppTone.muted,
        ),
    ],
  );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpace.s3,
    children: [
      Expanded(child: AppText(label, strong: strong)),
      AppText(value, strong: strong, align: TextAlign.right),
    ],
  );
}
