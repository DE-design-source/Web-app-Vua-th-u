import 'package:buildmap/features/contractor/contractor_explore_controller.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/widgets/project_map.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// "Bản đồ" của Khám phá: bản đồ dự án của tôi (đang tải, lỗi kèm thử lại, có dữ liệu).
class ExploreMap extends StatelessWidget {
  const ExploreMap({
    super.key,
    required this.controller,
    required this.tileUrl,
    required this.onOpen,
  });

  final ContractorExploreController controller;
  final String tileUrl;
  final ValueChanged<NtProject> onOpen;

  @override
  Widget build(BuildContext context) {
    if (!controller.mapLoaded) {
      if (controller.mapError.isNotEmpty && !controller.mapLoading) {
        return AppEmptyState.error(
          controller.mapError,
          onRetry: controller.loadMap,
        );
      }
      return const AppLoading();
    }
    return ProjectMap(
      projects: controller.located,
      tileUrl: tileUrl,
      onOpen: onOpen,
    );
  }
}
