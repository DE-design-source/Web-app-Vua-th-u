import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_gate.dart';
import 'package:buildmap/app/guest_sign_in.dart';
import 'package:buildmap/app/shell_tabs.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/pages/contractor_capture_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_logo_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_pin_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_profile_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_project_form_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_project_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_report_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_site_page.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Trang của nhà thầu theo đường dẫn `/nt/...`; chỉ gọi khi đã đăng nhập bằng tài khoản nhà thầu.
Widget contractorPage(AppDeps deps, List<String> parts, Object? arguments) {
  final repo = deps.contractor;
  // Hết phiên thì màn chụp được giữ lại: chỉ tải lên khi vào lại đúng tài khoản đã chụp.
  final ownerId = deps.session.me?.user.id;
  Future<bool> ensureSignedIn(BuildContext context) =>
      contractorSignIn(context, deps, ownerId);
  return switch (parts) {
    ['nt', 'capture'] => ContractorCapturePage(
      repo: repo,
      location: deps.location,
      settings: deps.contractorSettings,
      gallery: deps.gallery,
      pending: deps.pendingMedia,
      navBar: shellNavBar(mainNavTabs),
      ensureSignedIn: ensureSignedIn,
      onAccount: (context) => Navigator.pushNamed(context, AppRoutes.ntAccount),
    ),
    ['nt', 'profile'] => ContractorProfilePage(
      repo: repo,
      settings: deps.contractorSettings,
    ),
    ['nt', 'logo'] => ContractorLogoPage(repo: repo),
    ['nt', 'pin'] => ContractorPinPage(
      repo: repo,
      initial: arguments is LatLng ? arguments : null,
      location: deps.location,
    ),
    ['nt', 'projects', 'new'] => ContractorProjectFormPage(
      repo: repo,
      location: deps.location,
    ),
    ['nt', 'projects', final id] when int.tryParse(id) != null =>
      ContractorProjectPage(repo: repo, id: int.parse(id)),
    ['nt', 'projects', final id, 'edit'] when int.tryParse(id) != null =>
      arguments is NtProject
          ? ContractorProjectFormPage(
              repo: repo,
              project: arguments,
              location: deps.location,
            )
          : ContractorProjectPage(repo: repo, id: int.parse(id)),
    ['nt', 'projects', final id, 'capture'] when int.tryParse(id) != null =>
      ContractorCapturePage(
        repo: repo,
        location: deps.location,
        projectId: int.parse(id),
        ensureSignedIn: ensureSignedIn,
        settings: deps.contractorSettings,
        gallery: deps.gallery,
        pending: deps.pendingMedia,
        navBar: shellNavBar(mainNavTabs),
        onExit: _exitTo(deps),
      ),
    ['nt', 'sites', final id, 'capture'] when int.tryParse(id) != null =>
      ContractorCapturePage(
        repo: repo,
        location: deps.location,
        site: arguments is NtSite ? arguments : _site(int.parse(id)),
        ensureSignedIn: ensureSignedIn,
        settings: deps.contractorSettings,
        gallery: deps.gallery,
        pending: deps.pendingMedia,
        navBar: shellNavBar(mainNavTabs),
        onExit: _exitTo(deps),
      ),
    ['nt', 'projects', final pid, 'logs', final lid, 'report']
        when int.tryParse(pid) != null && int.tryParse(lid) != null =>
      ContractorReportPage(
        repo: repo,
        projectId: int.parse(pid),
        logId: int.parse(lid),
        uploaded: arguments is int ? arguments : 0,
        settings: deps.contractorSettings,
      ),
    ['nt', 'sites', final id] when int.tryParse(id) != null =>
      ContractorSitePage(
        repo: repo,
        site: arguments is NtSite ? arguments : _site(int.parse(id)),
      ),
    _ => AppGate(deps: deps),
  };
}

/// Bấm tab ở màn chụp mở từ trang con: đóng hết trang con rồi chuyển tab.
void Function(BuildContext, AppShellExit) _exitTo(AppDeps deps) =>
    (context, exit) {
      Navigator.popUntil(context, (route) => route.isFirst);
      deps.ntTab.value = exit.index;
    };

/// Mở bằng đường dẫn (không có tham số): trang tự tải chi tiết theo [id].
NtSite _site(int id) => NtSite(
  id: id,
  address: '',
  provinceName: '',
  stage: '',
  contractor: '',
  at: null,
  photos: 0,
  coverUrl: '',
  lat: null,
  lng: null,
);
