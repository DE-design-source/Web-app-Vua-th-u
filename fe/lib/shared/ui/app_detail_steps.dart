import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Trạng thái một bước; khớp `state` của máy chủ.
enum AppStepState {
  done,
  current,
  bad,
  todo;

  static AppStepState of(String value) => AppStepState.values.firstWhere(
    (s) => s.name == value,
    orElse: () => AppStepState.todo,
  );
}

/// Vòng tròn của một bước: đã xong có dấu check, đang làm viền xanh và số.
class AppStepDot extends StatelessWidget {
  const AppStepDot({
    super.key,
    required this.state,
    required this.number,
    this.brand = false,
  });

  final AppStepState state;
  final int number;

  /// Bước đã xong tô xanh đậm thương hiệu thay cho xanh lá.
  final bool brand;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (fill, line, mark) = switch (state) {
      AppStepState.done => (brand ? c.brand : c.success, null, AppIcons.done),
      AppStepState.bad => (c.danger, null, AppIcons.failed),
      AppStepState.current => (c.surface, c.primary, null),
      AppStepState.todo => (c.surface, c.borderStrong, null),
    };
    return Container(
      width: AppSpace.s6,
      height: AppSpace.s6,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: line == null ? null : Border.all(color: line, width: 2),
      ),
      child: mark != null
          ? Icon(mark, size: AppFont.lg, color: c.onBrand)
          : AppText(
              '$number',
              size: AppTextSize.caption,
              tone: state == AppStepState.current
                  ? AppTone.primary
                  : AppTone.muted,
              strong: true,
            ),
    );
  }
}

/// Hàng mốc nối nhau; [current] tính từ 1.
class AppStageTrack extends StatelessWidget {
  const AppStageTrack({super.key, required this.total, required this.current});

  final int total;
  final int current;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      label: 'Mốc $current trên $total',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 1; i <= total; i++) ...[
            AppStepDot(
              number: i,
              brand: true,
              state: i < current
                  ? AppStepState.done
                  : i == current
                  ? AppStepState.current
                  : AppStepState.todo,
            ),
            if (i < total)
              Expanded(
                child: Container(
                  height: 2,
                  color: i < current ? c.brand : c.borderStrong,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class AppStepItem {
  const AppStepItem({
    required this.title,
    required this.state,
    this.subtitle = '',
    this.hint = '',
  });

  final String title;
  final AppStepState state;
  final String subtitle;
  final String hint;
}

/// Danh sách bước dọc, các vòng tròn nối bằng đường thẳng.
class AppStepList extends StatelessWidget {
  const AppStepList({super.key, required this.items});

  final List<AppStepItem> items;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, item) in items.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s3,
              children: [
                Column(
                  children: [
                    AppStepDot(state: item.state, number: i + 1),
                    if (i < items.length - 1)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: item.state == AppStepState.done
                              ? c.success
                              : c.borderStrong,
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: identical(item, items.last) ? 0 : AppSpace.s4,
                    ),
                    child: _StepText(item),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _StepText extends StatelessWidget {
  const _StepText(this.item);

  final AppStepItem item;

  @override
  Widget build(BuildContext context) {
    final todo = item.state == AppStepState.todo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          item.title,
          size: AppTextSize.large,
          tone: todo ? AppTone.muted : AppTone.normal,
          strong: true,
        ),
        if (item.subtitle.isNotEmpty)
          AppText(item.subtitle, size: AppTextSize.small, tone: AppTone.muted),
        if (item.hint.isNotEmpty)
          AppText(
            item.hint,
            tone: item.state == AppStepState.bad
                ? AppTone.danger
                : AppTone.normal,
          ),
      ],
    );
  }
}
