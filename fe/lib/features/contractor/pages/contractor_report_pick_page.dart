import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_report_pick_controller.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/home_project_row.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// "Báo cáo KH": chọn dự án để gửi báo cáo nhật ký mới nhất cho khách.
class ContractorReportPickPage extends StatefulWidget {
  const ContractorReportPickPage({
    super.key,
    required this.repo,
    this.clock = DateTime.now,
  });

  final ContractorRepository repo;
  final DateTime Function() clock;

  @override
  State<ContractorReportPickPage> createState() =>
      _ContractorReportPickPageState();
}

class _ContractorReportPickPageState extends State<ContractorReportPickPage> {
  late final ContractorReportPickController _controller =
      ContractorReportPickController(widget.repo);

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

  Future<void> _onPick(NtProject project) async {
    final logId = await _controller.latestLog(project);
    if (!mounted) return;
    if (logId == null) {
      final notice = _controller.notice;
      if (notice.isEmpty) return;
      // Chưa có nhật ký: chỉ nhắc việc; còn lại là lỗi tải.
      if (project.logs == 0) {
        showAppSnackBar(context, notice);
      } else {
        showAppError(context, notice);
      }
      return;
    }
    await Navigator.pushNamed(context, AppRoutes.ntReport(project.id, logId));
  }

  /// Đã có danh sách mà tải lại lỗi: báo, giữ danh sách cũ.
  Future<void> _onRefresh() async {
    await _controller.load();
    final error = _controller.error;
    if (mounted && _controller.rows != null && error.isNotEmpty) {
      showAppError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Gửi báo cáo cho khách',
    body: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => RefreshIndicator(
        onRefresh: _onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s4,
                AppSpace.s3,
                AppSpace.s4,
                AppSpace.s3,
              ),
              sliver: SliverToBoxAdapter(child: _Filters(_controller)),
            ),
            ..._content(),
            const SliverPadding(padding: EdgeInsets.only(bottom: AppSpace.s8)),
          ],
        ),
      ),
    ),
  );

  List<Widget> _content() {
    final c = _controller;
    final rows = c.rows;
    final items = c.items;
    if (rows == null || items.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: rows == null && c.loading
              ? const AppLoading()
              : rows == null
              ? AppEmptyState.error(c.error, onRetry: c.load)
              : AppEmptyState(
                  title: rows.isEmpty
                      ? 'Chưa có dự án.'
                      : 'Không có dự án ở mục này',
                  icon: AppIcons.stage,
                ),
        ),
      ];
    }
    final now = widget.clock();
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        sliver: SliverList.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s3),
          itemBuilder: (context, index) {
            final p = items[index];
            return HomeProjectRow(
              project: p,
              cover: widget.repo.coverSource(p.cover, p.coverUrl),
              now: now,
              onTap: () => unawaited(_onPick(p)),
            );
          },
        ),
      ),
    ];
  }
}

class _Filters extends StatelessWidget {
  const _Filters(this.controller);

  final ContractorReportPickController controller;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpace.s3,
    children: [
      const AppText(
        'Chọn dự án để gửi báo cáo nhật ký mới nhất.',
        tone: AppTone.muted,
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: AppSpace.s2,
          children: [
            for (final (status, label) in ntStatusFilters)
              AppFilterChip(
                label: label,
                selected: controller.filter == status,
                onTap: () => controller.select(status),
              ),
          ],
        ),
      ),
    ],
  );
}
