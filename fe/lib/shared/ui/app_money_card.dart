import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_progress.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ tiền của CTV: đã nhận, chờ thanh toán, đang chờ duyệt, tiến độ tới lần thanh toán.
class AppMoneyCard extends StatelessWidget {
  const AppMoneyCard({
    super.key,
    required this.paid,
    required this.owed,
    required this.reviewing,
    required this.approved,
    required this.payMin,
    required this.note,
    this.onTap,
    this.onHistory,
    this.footer,
  });

  final int paid;
  final int owed;
  final int reviewing;
  final int approved;
  final int payMin;
  final String note;
  final VoidCallback? onTap;

  /// Có thì hiện link "Lịch sử →" cạnh chữ "ĐÃ NHẬN".
  final VoidCallback? onHistory;

  /// Phần thêm dưới cùng, ví dụ tài khoản nhận tiền.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: c.surface,
      elevation: 1,
      shadowColor: AppShadow.lg.color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s3,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: AppText(
                          'ĐÃ NHẬN',
                          size: AppTextSize.caption,
                          tone: AppTone.muted,
                          strong: true,
                        ),
                      ),
                      if (onHistory case final h?)
                        AppLinkButton(label: 'Lịch sử →', onPressed: h),
                    ],
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formatMoney(paid),
                      style: TextStyle(
                        fontSize: AppFont.xxl,
                        fontWeight: AppFont.bold,
                        color: c.text,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                spacing: AppSpace.s2,
                children: [
                  Expanded(
                    child: _MoneyTile('Chờ thanh toán', formatMoney(owed)),
                  ),
                  Expanded(
                    child: _MoneyTile('Đang chờ duyệt', formatMoney(reviewing)),
                  ),
                ],
              ),
              Row(
                children: [
                  const Expanded(
                    child: AppText(
                      'Lần thanh toán tới',
                      size: AppTextSize.small,
                      strong: true,
                    ),
                  ),
                  AppText(
                    '${approved.clamp(0, payMin)}/$payMin hồ sơ',
                    size: AppTextSize.small,
                    tone: AppTone.primary,
                    strong: true,
                  ),
                ],
              ),
              AppSegmentBar(total: payMin, filled: approved),
              AppText(note, tone: AppTone.muted),
              ?footer,
            ],
          ),
        ),
      ),
    );
  }
}

class _MoneyTile extends StatelessWidget {
  const _MoneyTile(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpace.s3,
      vertical: AppSpace.s2,
    ),
    decoration: BoxDecoration(
      color: AppColors.of(context).surfaceAlt,
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(label, size: AppTextSize.caption, tone: AppTone.muted),
        AppText(value, size: AppTextSize.large, bold: true),
      ],
    ),
  );
}

class AppCell {
  const AppCell(this.label, this.value);

  final String label;
  final String value;
}

/// Bảng ô viền mảnh: nhãn nhỏ trên, giá trị dưới; mỗi hàng tối đa [columns] ô.
class AppCellGrid extends StatelessWidget {
  const AppCellGrid({
    super.key,
    required this.cells,
    this.columns = 2,
    this.header,
  });

  final List<AppCell> cells;
  final int columns;

  /// Hàng đầu rộng hết bảng, nền xám, giá trị chữ lớn.
  final AppCell? header;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final side = BorderSide(color: c.field);
    final rows = <List<AppCell>>[
      for (var i = 0; i < cells.length; i += columns)
        cells.sublist(i, (i + columns).clamp(0, cells.length)),
    ];
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        border: Border.fromBorderSide(side),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        children: [
          if (header case final h?)
            Container(
              width: double.infinity,
              color: c.surfaceAlt,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s3,
                vertical: AppSpace.s2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(h.label, size: AppTextSize.caption, strong: true),
                  AppText(h.value, size: AppTextSize.display, bold: true),
                ],
              ),
            ),
          for (final (r, row) in rows.indexed)
            DecoratedBox(
              decoration: BoxDecoration(
                border: r == 0 && header == null ? null : Border(top: side),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, cell) in row.indexed)
                      Expanded(
                        flex: row.length == 1 ? columns : 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: i == 0 ? null : Border(left: side),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s3,
                              vertical: AppSpace.s2,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  cell.label,
                                  size: AppTextSize.caption,
                                  strong: true,
                                ),
                                AppText(cell.value, size: AppTextSize.large),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
