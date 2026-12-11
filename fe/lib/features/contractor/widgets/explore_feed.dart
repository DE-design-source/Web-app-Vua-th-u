import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_explore_controller.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/features/contractor/widgets/explore_card.dart';
import 'package:buildmap/features/contractor/widgets/explore_contact_sheet.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Mở link; [failure] là câu báo khi không mở được. [inApp]: trang web Vua Thầu
/// (hồ sơ năng lực) mở ngay trong app; còn lại (gọi điện, Zalo) mở bằng app ngoài.
typedef ExploreOpen = void Function(Uri uri, String failure, {bool inApp});

/// Danh sách tin Khám phá: đang tải, lỗi, rỗng, không tìm thấy, có dữ liệu; kéo để tải lại.
class ExploreFeed extends StatelessWidget {
  const ExploreFeed({
    super.key,
    required this.controller,
    required this.repo,
    required this.onOpen,
  });

  final ContractorExploreController controller;
  final ContractorRepository repo;
  final ExploreOpen onOpen;

  Future<void> _contact(BuildContext context, NtExploreItem item) async {
    final choice = await showExploreContact(context, item);
    switch (choice) {
      case ExploreContact.call:
        onOpen(Uri(scheme: 'tel', path: item.phone), 'Không gọi được.');
      case ExploreContact.zalo:
        onOpen(zaloUri(item.phone), 'Không mở được Zalo.');
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = controller.items;
    if (items.isEmpty) {
      if (controller.isLoading || !controller.hasLoaded) {
        return const AppLoading();
      }
      if (controller.error.isNotEmpty) {
        return AppEmptyState.error(controller.error, onRetry: controller.load);
      }
    }
    final now = DateTime.now();
    return RefreshIndicator(
      onRefresh: controller.load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s4,
          AppSpace.s1,
          AppSpace.s4,
          AppSpace.s4,
        ),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: items.isEmpty ? 1 : items.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            if (items.isEmpty) {
              return _ExploreEmpty(filtered: controller.isFiltered);
            }
            return controller.error.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s3),
                    child: AppAlert(controller.error, tone: AppStatusTone.bad),
                  );
          }
          final item = items[index - 1];
          final photo = item.photos.isEmpty ? '' : item.photos.first;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s3),
            child: ExploreCard(
              item: item,
              now: now,
              photoUrl: photo.isEmpty ? '' : repo.webUrl('$photo?size=small'),
              onPortfolio: () => onOpen(
                Uri.parse(repo.webUrl(item.portfolio)),
                'Không mở được hồ sơ năng lực.',
                inApp: true,
              ),
              onContact: () => unawaited(_contact(context, item)),
            ),
          );
        },
      ),
    );
  }
}

class _ExploreEmpty extends StatelessWidget {
  const _ExploreEmpty({required this.filtered});

  final bool filtered;

  @override
  Widget build(BuildContext context) => filtered
      ? const AppEmptyState(
          icon: AccountIcons.explore,
          title: 'Chưa có hoạt động thi công phù hợp',
          message: 'Thử bỏ bớt bộ lọc hoặc tìm từ khoá khác.',
        )
      : const AppEmptyState(
          icon: AccountIcons.explore,
          title: 'Chưa có hoạt động thi công',
          message: 'Nhật ký mới của các nhà thầu sẽ hiện ở đây.',
        );
}
