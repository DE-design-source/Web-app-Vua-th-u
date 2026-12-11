import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_detail_steps.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_progress.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// "Tiến trình duyệt": thanh đoạn và các bước của hồ sơ.
class DossierSteps extends StatelessWidget {
  const DossierSteps(this.steps, {super.key});

  final List<DossierStepModel> steps;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final states = [for (final s in steps) AppStepState.of(s.state)];
    final filled = states.lastIndexWhere((s) => s != AppStepState.todo) + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        const AppSectionHeader('TIẾN TRÌNH DUYỆT', small: true),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              AppSegmentBar(
                total: steps.length,
                filled: filled,
                colors: [
                  for (final s in states)
                    switch (s) {
                      AppStepState.done => c.success,
                      AppStepState.current => c.primary,
                      AppStepState.bad => c.danger,
                      AppStepState.todo => c.border,
                    },
                ],
              ),
              AppStepList(
                items: [
                  for (final (i, step) in steps.indexed)
                    AppStepItem(
                      title: step.title,
                      state: states[i],
                      subtitle: _who(step),
                      hint: step.hint,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _who(DossierStepModel step) {
    final at = step.at;
    return at == null ? step.who : '${step.who} · ${formatDateTime(at)}';
  }
}

/// "Lịch sử (n)": nhật ký thay đổi, bấm để mở.
class DossierLogs extends StatelessWidget {
  const DossierLogs(this.logs, {super.key});

  final List<DossierLogModel> logs;

  @override
  Widget build(BuildContext context) => AppCard(
    padded: false,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
      child: AppExpandTile(
        icon: AppIcons.history,
        title: 'Lịch sử (${logs.length})',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s3,
          children: [
            for (final log in logs.reversed)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    formatDateTime(log.at),
                    size: AppTextSize.caption,
                    tone: AppTone.muted,
                  ),
                  AppText('${log.action} · ${log.actor}'),
                  if (log.note.isNotEmpty)
                    AppText(
                      log.note,
                      size: AppTextSize.small,
                      tone: AppTone.muted,
                    ),
                ],
              ),
          ],
        ),
      ),
    ),
  );
}
