import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

class _HeaderValue extends StatelessWidget {
  const _HeaderValue(this.value, {this.onTap});

  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText(value, size: AppTextSize.display, bold: true);
    if (onTap == null) return text;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.of(context).text),
            ),
          ),
          child: text,
        ),
      ),
    );
  }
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
    this.onHeaderTap,
  });

  final List<AppCell> cells;
  final int columns;

  /// Hàng đầu rộng hết bảng, nền xám, giá trị chữ lớn.
  final AppCell? header;

  /// Có thì giá trị ở [header] gạch chân, bấm được.
  final VoidCallback? onHeaderTap;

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
                  _HeaderValue(h.value, onTap: onHeaderTap),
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
