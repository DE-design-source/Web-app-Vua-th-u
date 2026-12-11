import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_list_controller.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:material_ui/material_ui.dart';

/// Nút "Tải thêm" cuối danh sách hồ sơ khi máy chủ còn hồ sơ chưa gửi về.
class DossierLoadMore extends StatelessWidget {
  const DossierLoadMore({super.key, required this.controller});

  final DossierListController controller;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.s4,
      AppSpace.s6,
      AppSpace.s4,
      0,
    ),
    child: AppButton(
      label: 'Tải thêm hồ sơ',
      variant: AppButtonVariant.secondary,
      loading: controller.loadingMore,
      onPressed: controller.loadingMore
          ? null
          : () => unawaited(controller.loadMore()),
    ),
  );
}
