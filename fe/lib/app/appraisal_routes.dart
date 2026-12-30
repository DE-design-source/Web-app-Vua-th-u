import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_gate.dart';
import 'package:buildmap/app/appraisal_capture.dart';
import 'package:buildmap/features/appraisal/appraisal_detail_controller.dart';
import 'package:buildmap/features/appraisal/appraisal_list_controller.dart';
import 'package:buildmap/features/appraisal/appraisal_nearby_controller.dart';
import 'package:buildmap/features/appraisal/pages/appraisal_list_page.dart';
import 'package:buildmap/features/appraisal/pages/appraisal_nearby_page.dart';
import 'package:buildmap/features/appraisal/pages/appraisal_page.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_panel.dart';
import 'package:material_ui/material_ui.dart';

/// Trang thẩm định (`/appraisals`, `/appraisals/nearby`, `/appraisals/<id>`); chỉ gọi khi CTV có cờ thẩm định viên.
Widget appraisalPage(AppDeps deps, List<String> parts) => switch (parts) {
  ['appraisals'] => AppraisalListPage(
    controller: AppraisalListController(deps.appraisal),
    repository: deps.appraisal,
  ),
  ['appraisals', 'nearby'] => AppraisalNearbyPage(
    controller: AppraisalNearbyController(deps.appraisal, deps.location),
    repository: deps.appraisal,
    openUrl: deps.openUrl,
  ),
  ['appraisals', final id] when int.tryParse(id) != null => AppraisalPage(
    controller: AppraisalDetailController(deps.appraisal, int.parse(id)),
    repository: deps.appraisal,
    tipsGood: deps.session.config?.tipsGood ?? const [],
    tipsCare: deps.session.config?.tipsCare ?? const [],
    capture: (context, id) => openAppraisalCapture(deps, context, id),
  ),
  _ => AppGate(deps: deps),
};

/// Khung "Thẩm định công trình" trên trang hồ sơ [id]; null với CTV thường.
Widget? dossierAppraisal(AppDeps deps, int id) =>
    deps.session.me?.user.canAppraise ?? false
    ? AppraisalPanel(
        repository: deps.appraisal,
        houseId: id,
        tipsGood: deps.session.config?.tipsGood ?? const [],
        tipsCare: deps.session.config?.tipsCare ?? const [],
      )
    : null;
