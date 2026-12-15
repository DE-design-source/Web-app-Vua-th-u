import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_list_controller.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:buildmap/features/dossier/widgets/dossier_card.dart';
import 'package:buildmap/features/dossier/widgets/dossier_load_more.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_money_card.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:material_ui/material_ui.dart';

class DossierListPage extends StatefulWidget {
  const DossierListPage({
    super.key,
    required this.controller,
    required this.repository,
    required this.config,
    required this.userName,
    required this.onChanged,
    this.onCapture,
  });

  final DossierListController controller;
  final DossierRepository repository;
  final AppConfigModel config;
  final String userName;

  /// Gọi sau khi quay về từ hồ sơ.
  final VoidCallback onChanged;

  /// Mở màn chụp, như nút Chụp hình ở giữa thanh dưới.
  final VoidCallback? onCapture;

  @override
  State<DossierListPage> createState() => _DossierListPageState();
}

class _DossierListPageState extends State<DossierListPage> {
  Future<void> _onOpen(int id) async {
    await Navigator.pushNamed(context, AppRoutes.dossier(id));
    widget.onChanged();
  }

  void _onRoute(String route) => unawaited(Navigator.pushNamed(context, route));

  String get _shortName => widget.userName.trim().split(RegExp(r'\s+')).last;

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Chào $_shortName',
    subtitle: 'Cộng tác viên',
    showLogo: true,
    band: true,
    actions: [
      AppIconButton(
        icon: AppIcons.income,
        label: 'Ví',
        onPressed: () => _onRoute(AppRoutes.income),
      ),
      AppIconButton(
        icon: AppIcons.account,
        label: 'Tài khoản',
        onPressed: () => _onRoute(AppRoutes.account),
      ),
    ],
    body: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        return RefreshIndicator(
          onRefresh: controller.load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.s4,
                  AppSpace.s5,
                  AppSpace.s4,
                  AppSpace.s4,
                ),
                sliver: SliverToBoxAdapter(
                  child: _Header(
                    controller: controller,
                    payMin: widget.config.payMin,
                    onIncome: () => _onRoute(AppRoutes.income),
                  ),
                ),
              ),
              ..._content(controller),
              const SliverPadding(
                padding: EdgeInsets.only(bottom: AppSpace.s8),
              ),
            ],
          ),
        );
      },
    ),
  );

  List<Widget> _content(DossierListController controller) {
    if (controller.items.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: controller.loading
              ? const AppLoading()
              : controller.error.isNotEmpty
              ? AppEmptyState.error(controller.error, onRetry: controller.load)
              : controller.tab.isNotEmpty
              ? const AppEmptyState(
                  title: 'Không có hồ sơ ở mục này',
                  icon: AppIcons.dossier,
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
                  child: AppEmptyState(
                    boxed: true,
                    title: 'Nộp hồ sơ đầu tiên',
                    message:
                        'Chụp công trình đang xây (ít nhất '
                        '${widget.config.minPhotos} ảnh) rồi tải lên.',
                    icon: AppIcons.camera,
                    actionLabel: widget.onCapture == null
                        ? null
                        : 'Chụp ảnh công trình',
                    actionIcon: AppIcons.camera,
                    onAction: widget.onCapture,
                  ),
                ),
        ),
      ];
    }
    return [
      if (controller.error.isNotEmpty)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            0,
            AppSpace.s4,
            AppSpace.s4,
          ),
          sliver: SliverToBoxAdapter(
            child: AppAlert(controller.error, tone: AppStatusTone.bad),
          ),
        ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        sliver: SliverList.separated(
          itemCount: controller.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s6),
          itemBuilder: (context, index) {
            final dossier = controller.items[index];
            final cover = dossier.coverPhotoId;
            return DossierCard(
              dossier: dossier,
              status: widget.config.status(dossier.status),
              cover: cover == null
                  ? null
                  : AppPhotoSource(
                      widget.repository.photoUrl(cover, card: true),
                      widget.repository.photoHeaders,
                    ),
              onTap: () => _onOpen(dossier.id),
            );
          },
        ),
      ),
      if (controller.hasMore)
        SliverToBoxAdapter(child: DossierLoadMore(controller: controller)),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.controller,
    required this.payMin,
    required this.onIncome,
  });

  final DossierListController controller;
  final int payMin;
  final VoidCallback onIncome;

  @override
  Widget build(BuildContext context) {
    final summary = controller.summary;
    if (summary == null) return const SizedBox.shrink();
    final money = summary.money;
    final left = payMin - money.approved;
    final count =
        summary.tabs.where((t) => t.key.isEmpty).firstOrNull?.count ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        AppMoneyCard(
          paid: money.paid,
          owed: money.owed,
          reviewing: money.reviewing,
          approved: money.approved,
          payMin: payMin,
          note: left > 0
              ? 'Còn $left hồ sơ được duyệt nữa là kế toán chuyển khoản.'
              : 'Đủ ${money.approved} hồ sơ đã duyệt, kế toán sẽ chuyển khoản sớm.',
          onHistory: onIncome,
        ),
        if (summary.todo > 0)
          AppCallout(
            title: '${summary.todo} hồ sơ cần bạn xử lý',
            message: 'Bổ sung theo phản hồi rồi gửi lại.',
            onTap: () => unawaited(controller.selectTab('todo')),
          ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s2),
          child: AppSectionHeader('Hồ sơ của bạn', trailing: '$count hồ sơ'),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: AppSpace.s2,
            children: [
              for (final tab in summary.tabs)
                if (_alwaysShown.contains(tab.key) ||
                    tab.count > 0 ||
                    tab.key == controller.tab)
                  AppFilterChip(
                    label: tab.label,
                    count: tab.count,
                    selected: tab.key == controller.tab,
                    onTap: () => unawaited(controller.selectTab(tab.key)),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tab luôn hiện kể cả khi 0 hồ sơ: Tất cả, Đang duyệt, Đã duyệt.
const _alwaysShown = {'', 'reviewing', 'approved'};
