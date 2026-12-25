import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/support/support_topics.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Bước 1/2 của câu hỏi mới của CTV (luồng 2): chọn chủ đề để chuyển đúng người trả lời.
class SupportTopicPage extends StatefulWidget {
  const SupportTopicPage({super.key});

  @override
  State<SupportTopicPage> createState() => _SupportTopicPageState();
}

class _SupportTopicPageState extends State<SupportTopicPage> {
  String _topic = '';

  /// Bước 2 gửi xong thì thay bằng trang chat (trả true): bỏ luôn trang này khỏi ngăn trang.
  Future<void> _onNext() async {
    final sent = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.supportAsk(_topic),
    );
    if (sent != true || !mounted) return;
    final route = ModalRoute.of(context);
    if (route != null) Navigator.removeRoute(context, route);
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Bạn muốn hỏi về',
    bottom: AppButton(
      label: 'Tiếp tục',
      onPressed: _topic.isEmpty ? null : () => unawaited(_onNext()),
    ),
    body: ListView(
      padding: const EdgeInsets.all(AppSpace.s4),
      children: [
        const AppText(
          'Bước 1/2 · chọn chủ đề để chuyển đúng người trả lời',
          size: AppTextSize.small,
          tone: AppTone.muted,
        ),
        const SizedBox(height: AppSpace.s4),
        for (final topic in ctvSupportTopics) ...[
          SupportTopicCard(
            topic: topic,
            selected: topic.key == _topic,
            onTap: () => setState(() => _topic = topic.key),
          ),
          const SizedBox(height: AppSpace.s3),
        ],
      ],
    ),
  );
}

/// Ô một chủ đề: tên và chữ phụ; ô đang chọn viền vàng.
class SupportTopicCard extends StatelessWidget {
  const SupportTopicCard({
    super.key,
    required this.topic,
    required this.onTap,
    this.selected = false,
  });

  final SupportTopic topic;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: AppCard(
      selected: selected,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s1,
        children: [
          AppText(topic.title, strong: true),
          AppText(topic.subtitle, size: AppTextSize.small, tone: AppTone.muted),
        ],
      ),
    ),
  );
}
