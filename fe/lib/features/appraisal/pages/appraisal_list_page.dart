import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/appraisal/appraisal_list_controller.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_card.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_score_filter_bar.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_map_controls.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:material_ui/material_ui.dart';

/// Danh sách công trình cho thẩm định viên: tìm, kéo để tải lại, "Tải thêm".
class AppraisalListPage extends StatefulWidget {
  const AppraisalListPage({
    super.key,
    required this.controller,
    required this.repository,
  });

  final AppraisalListController controller;
  final AppraisalRepository repository;

  @override
  State<AppraisalListPage> createState() => _AppraisalListPageState();
}

class _AppraisalListPageState extends State<AppraisalListPage> {
  final TextEditingController _query = TextEditingController();

  AppraisalListController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _query.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Trang chi tiết trả `true` khi đã lưu phiếu: gắn nhãn "Đã chấm".
  Future<void> _onOpen(int id) async {
    final saved = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.appraisal(id),
    );
    if (saved == true) _controller.markAppraised(id);
  }

  /// Quét quanh tôi có thể đã lưu phiếu: tải lại để nhãn "Đã chấm" đúng.
  Future<void> _onNearby() async {
    await Navigator.pushNamed<Object?>(context, AppRoutes.appraisalsNearby);
    if (mounted) await _controller.load();
  }

  void _onSearch(String text) => unawaited(_controller.search(text));

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Thẩm định',
    subtitle: 'Chấm điểm công trình',
    actions: [
      AppIconButton(
        icon: AppIcons.map,
        label: 'Quét quanh tôi',
        onPressed: () => unawaited(_onNearby()),
      ),
    ],
    header: AppMapSearchBar(
      controller: _query,
      hint: 'Tìm địa chỉ, nhà thầu, mã hồ sơ',
      onSearch: _onSearch,
      onBrand: true,
    ),
    body: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => RefreshIndicator(
        onRefresh: _controller.load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: AppraisalScoreFilterBar(
                selected: _controller.filter,
                onSelect: (f) => unawaited(_controller.setFilter(f)),
              ),
            ),
            ..._content(),
            const SliverPadding(padding: EdgeInsets.only(bottom: AppSpace.s8)),
          ],
        ),
      ),
    ),
  );

  List<Widget> _content() {
    final controller = _controller;
    if (controller.items.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: controller.loading
              ? const AppLoading()
              : controller.error.isNotEmpty
              ? AppEmptyState.error(controller.error, onRetry: controller.load)
              : controller.isSearching
              ? AppEmptyState(
                  title: 'Không tìm thấy công trình',
                  message: 'Không có công trình khớp "${controller.query}".',
                  icon: AppIcons.search,
                  actionLabel: 'Xem tất cả',
                  onAction: () {
                    _query.clear();
                    _onSearch('');
                  },
                )
              : controller.filter != AppraisalScoreFilter.all
              ? AppEmptyState(
                  title: 'Không có công trình',
                  icon: AppIcons.dossier,
                  actionLabel: 'Xem tất cả',
                  onAction: () =>
                      unawaited(controller.setFilter(AppraisalScoreFilter.all)),
                )
              : const AppEmptyState(
                  title: 'Chưa có công trình để thẩm định',
                  message: 'Kéo xuống để tải lại khi có hồ sơ mới.',
                  icon: AppIcons.dossier,
                ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s4,
          AppSpace.s5,
          AppSpace.s4,
          AppSpace.s4,
        ),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              if (controller.error.isNotEmpty)
                AppAlert(controller.error, tone: AppStatusTone.bad),
              AppSectionHeader(
                controller.isSearching ? 'Kết quả tìm' : 'Công trình',
                trailing: '${controller.found} công trình',
              ),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        sliver: SliverList.separated(
          itemCount: controller.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s6),
          itemBuilder: (context, index) {
            final project = controller.items[index];
            final cover = project.coverId;
            return AppraisalCard(
              project: project,
              cover: cover == null
                  ? null
                  : AppPhotoSource(
                      widget.repository.photoUrl(
                        cover,
                        size: AppraisalPhotoSize.card,
                      ),
                      widget.repository.photoHeaders,
                    ),
              onTap: () => unawaited(_onOpen(project.id)),
            );
          },
        ),
      ),
      if (controller.hasMore)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            AppSpace.s6,
            AppSpace.s4,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: AppButton(
              label: 'Tải thêm công trình',
              variant: AppButtonVariant.secondary,
              loading: controller.loadingMore,
              onPressed: controller.loadingMore
                  ? null
                  : () => unawaited(controller.loadMore()),
            ),
          ),
        ),
    ];
  }
}
