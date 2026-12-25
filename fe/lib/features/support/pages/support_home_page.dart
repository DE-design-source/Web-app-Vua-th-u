import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/support/support_list_controller.dart';
import 'package:buildmap/features/support/support_topics.dart';
import 'package:buildmap/features/support/widgets/support_thread_tile.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// "Hỏi Vua Thầu" của nhà thầu (NT4): lưới chủ đề, dưới là câu hỏi đã hỏi.
class SupportHomePage extends StatefulWidget {
  const SupportHomePage({
    super.key,
    required this.controller,
    this.onChanged,
    this.clock = DateTime.now,
  });

  final SupportListController controller;

  /// Báo khung tab đếm lại tin chưa xem sau khi xem một câu hỏi.
  final VoidCallback? onChanged;
  final DateTime Function() clock;

  @override
  State<SupportHomePage> createState() => _SupportHomePageState();
}

class _SupportHomePageState extends State<SupportHomePage> {
  SupportListController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onOpen(String route) async {
    await Navigator.pushNamed<Object?>(context, route);
    if (!mounted) return;
    widget.onChanged?.call();
    await _controller.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Hỏi Vua Thầu',
    subtitle: 'Chọn chủ đề cần hỏi',
    body: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => RefreshIndicator(
        onRefresh: _controller.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpace.s4),
          children: [
            _TopicGrid(
              onTap: (t) => unawaited(_onOpen(AppRoutes.supportAsk(t.key))),
            ),
            const SizedBox(height: AppSpace.s6),
            const AppSectionHeader('Câu hỏi của bạn'),
            const SizedBox(height: AppSpace.s3),
            ..._threads(),
          ],
        ),
      ),
    ),
  );

  List<Widget> _threads() {
    final c = _controller;
    if (c.items.isEmpty) {
      return [
        if (c.loading)
          const AppLoading()
        else if (c.error.isNotEmpty)
          AppEmptyState.error(c.error, onRetry: c.load)
        else
          const AppEmptyState(title: 'Chưa có câu hỏi', icon: AppIcons.chat),
      ];
    }
    final now = widget.clock();
    return [
      if (c.error.isNotEmpty) AppAlert(c.error, tone: AppStatusTone.bad),
      for (final t in c.items) ...[
        SupportThreadTile(
          thread: t,
          contractor: true,
          now: now,
          onTap: () => unawaited(_onOpen(AppRoutes.supportThread(t.id))),
        ),
        const SizedBox(height: AppSpace.s3),
      ],
    ];
  }
}

/// Sáu ô chủ đề, hai cột.
class _TopicGrid extends StatelessWidget {
  const _TopicGrid({required this.onTap});

  final ValueChanged<SupportTopic> onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = (box.maxWidth - AppSpace.s3) / 2;
      return Wrap(
        spacing: AppSpace.s3,
        runSpacing: AppSpace.s3,
        children: [
          for (final topic in contractorSupportTopics)
            SizedBox(
              width: width,
              child: AppCard(
                onTap: () => onTap(topic),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.s1,
                  children: [
                    AppText(topic.title, strong: true),
                    AppText(
                      topic.subtitle,
                      size: AppTextSize.small,
                      tone: AppTone.muted,
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}
