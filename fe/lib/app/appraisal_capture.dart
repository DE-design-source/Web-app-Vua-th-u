import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

const DossierFields _blank = DossierFields(
  address: '',
  contractorName: '',
  contractorPhone: '',
  floors: null,
  stage: '',
);

/// Chụp ảnh thẩm định cho công trình [id] (30/12/2026): mở màn chụp, tải xong thì nộp luôn hồ sơ thẩm định
/// (máy chủ ghi nhận, gắn vào công trình [id]); không điền thông tin nào.
Future<void> openAppraisalCapture(
  AppDeps deps,
  BuildContext context,
  int id,
) async {
  final dossier = await Navigator.pushNamed<Object?>(
    context,
    AppRoutes.appraisalCapture(id),
  );
  if (dossier is! int || !context.mounted) return;
  try {
    await deps.dossiers.submit(dossier, _blank, base: _blank);
  } on ApiException catch (e) {
    if (e.code != dossierReloadFailed) {
      if (context.mounted) showAppError(context, e.message);
      return;
    }
  }
  if (context.mounted) showAppSuccess(context, 'Đã ghi nhận hồ sơ thẩm định.');
}
