import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/support/support_list_controller.dart';
import 'package:buildmap/features/support/widgets/support_thread_tile.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_map_controls.dart';
import 'package:material_ui/material_ui.dart';

/// "Hỗ trợ" của CTV (luồng 1): câu hỏi đã hỏi, tìm, nút "Hỏi mới".
class SupportListPage extends StatefulWidget {
  const SupportListPage({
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
  State<SupportListPage> createState() => _SupportListPageState();
}

class _SupportListPageState extends State<SupportListPage> {
  final TextEditingController _search = TextEditingController();

  SupportListController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _search.dispose();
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
    title: 'Hỗ trợ',
    header: AppMapSearchBar(
      controller: _search,
      hint: 'Tìm câu hỏi',
      onBrand: true,
      onSearch: (q) => unawaited(_controller.search(q)),
    ),
    bottom: AppButton(
      label: 'Hỏi mới',
      icon: AppIcons.add,
      onPressed: () => unawaited(_onOpen(AppRoutes.supportNew)),
    ),
    body: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) =>
          RefreshIndicator(onRefresh: _controller.load, child: _body()),
    ),
  );

  Widget _body() {
    final c = _controller;
    if (c.items.isEmpty) {
      final Widget state = c.loading
          ? const AppLoading()
          : c.error.isNotEmpty
          ? AppEmptyState.error(c.error, onRetry: c.load)
          : c.query.isNotEmpty
          ? const AppEmptyState(
              title: 'Không tìm thấy câu hỏi',
              icon: AppIcons.search,
            )
          : const AppEmptyState(title: 'Chưa có câu hỏi', icon: AppIcons.chat);
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.s4),
        children: [state],
      );
    }
    final now = widget.clock();
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.s4),
      itemCount: c.items.length + (c.error.isEmpty ? 0 : 1),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s3),
      itemBuilder: (context, index) {
        if (c.error.isNotEmpty && index == 0) {
          return AppAlert(c.error, tone: AppStatusTone.bad);
        }
        final t = c.items[index - (c.error.isEmpty ? 0 : 1)];
        return SupportThreadTile(
          thread: t,
          contractor: false,
          now: now,
          onTap: () => unawaited(_onOpen(AppRoutes.supportThread(t.id))),
        );
      },
    );
  }
}
