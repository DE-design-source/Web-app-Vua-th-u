import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_gate.dart';
import 'package:buildmap/app/contractor_routes.dart';
import 'package:buildmap/app/feedback_prompt.dart';
import 'package:buildmap/app/guest_settings_route.dart';
import 'package:buildmap/app/shell_tabs.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/app/guest_sign_in.dart';
import 'package:buildmap/app/login_route.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/features/account/account_controller.dart';
import 'package:buildmap/features/account/pages/account_page.dart';
import 'package:buildmap/features/account/pages/bank_page.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/login_link_model.dart';
import 'package:buildmap/features/auth/pages/register_contractor_page.dart';
import 'package:buildmap/features/auth/pages/register_page.dart';
import 'package:buildmap/features/auth/pages/register_personal_page.dart';
import 'package:buildmap/features/auth/pages/role_page.dart';
import 'package:buildmap/features/auth/register_contractor_controller.dart';
import 'package:buildmap/features/auth/register_ctv_controller.dart';
import 'package:buildmap/features/auth/register_personal_controller.dart';
import 'package:buildmap/features/contractor/pages/contractor_account_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_logo_page.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/capture_options.dart';
import 'package:buildmap/features/dossier/dossier_detail_controller.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:buildmap/features/dossier/photo_check_controller.dart';
import 'package:buildmap/features/dossier/photo_check_repository.dart';
import 'package:buildmap/features/dossier/pages/dossier_page.dart';
import 'package:buildmap/features/income/income_controller.dart';
import 'package:buildmap/features/income/pages/income_page.dart';
import 'package:buildmap/features/income/pages/payout_page.dart';
import 'package:buildmap/features/site/pages/public_site_page.dart';
import 'package:buildmap/features/site/public_site_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Trang dựng một lần cho mỗi route, để controller không bị tạo lại khi route vẽ lại.
Route<Object?> buildRoute(AppDeps deps, RouteSettings settings) {
  final page = _page(deps, settings);
  return MaterialPageRoute<Object?>(settings: settings, builder: (_) => page);
}

Widget _page(AppDeps deps, RouteSettings settings) {
  final config = deps.session.config;
  final parts = Uri.parse(settings.name ?? '/').pathSegments;
  if (config == null) return AppGate(deps: deps);
  final isContractor = deps.session.me?.user.isContractor ?? false;
  return switch (parts) {
    ['register'] => RegisterPage(
      controller: AuthController(deps.auth, deps.session),
      picks: RegisterCtvController(deps.auth),
      config: config,
      phone: settings.arguments is String ? settings.arguments! as String : '',
    ),
    ['register-role'] => switch (settings.arguments) {
      final RoleAccount account => RolePage(
        phone: account.phone,
        account: account,
      ),
      final String phone => RolePage(phone: phone),
      _ => const RolePage(phone: ''),
    },
    ['register-contractor'] => RegisterContractorPage(
      controller: RegisterContractorController(
        deps.auth,
        deps.session,
        uploadLogo: (file) async => deps.contractor.uploadLogo(file),
      ),
      pickLogo: pickLogoFromGallery,
      phone: switch (settings.arguments) {
        final String phone => phone,
        _ => '',
      },
    ),
    ['register-personal'] => RegisterPersonalPage(
      controller: RegisterPersonalController(
        deps.auth,
        deps.session,
        switch (settings.arguments) {
          final String phone => phone,
          _ => '',
        },
      ),
    ),
    ['login'] => LoginRoute(
      deps: deps,
      link: switch (settings.arguments) {
        final LoginLinkModel link => link,
        _ => null,
      },
    ),
    ['capture'] when deps.session.isGuest => _capture(
      deps,
      config,
      null,
      ensureSignedIn: (context) => guestSignIn(context, deps),
      navBar: shellNavBar(mainNavTabs),
    ),
    ['guest-settings'] when deps.session.isGuest => guestSettingsPage(deps),
    ['public-sites', final id] when int.tryParse(id) != null => Builder(
      builder: (context) => PublicSitePage(
        controller: PublicSiteController(deps.sites, int.parse(id)),
        openUrl: deps.openUrl,
        onLogin: deps.session.isGuest
            ? () => unawaited(Navigator.pushNamed(context, AppRoutes.login))
            : null,
      ),
    ),
    _ when deps.session.me == null => AppGate(deps: deps),
    ['nt', 'account'] when isContractor => Builder(
      builder: (context) => ContractorAccountPage(
        repo: deps.contractor,
        session: deps.session,
        settings: deps.contractorSettings,
        onFeedback: () => unawaited(openFeedbackSheet(context, deps.feedback)),
      ),
    ),
    ['nt', ...] when isContractor => contractorPage(
      deps,
      parts,
      settings.arguments,
    ),
    _ when isContractor => AppGate(deps: deps),
    ['capture'] => _capture(
      deps,
      config,
      null,
      navBar: shellNavBar(ctvNavTabs),
    ),
    ['dossiers', final id, 'capture'] when int.tryParse(id) != null => _capture(
      deps,
      config,
      int.parse(id),
    ),
    ['dossiers', final id] when int.tryParse(id) != null => DossierPage(
      controller: DossierDetailController(deps.dossiers, int.parse(id)),
      config: config,
    ),
    ['payouts', final id] when int.tryParse(id) != null => PayoutPage(
      controller: IncomeController(() => deps.income.payout(int.parse(id))),
      repository: deps.income,
    ),
    ['income'] => IncomePage(
      controller: IncomeController(deps.income.income),
      config: config,
    ),
    ['account'] => AccountPage(
      session: deps.session,
      controller: AccountController(deps.account, deps.session),
    ),
    ['account', 'bank'] => BankPage(
      controller: AccountController(deps.account, deps.session),
      banks: config.banks,
    ),
    _ => AppGate(deps: deps),
  };
}

Widget _capture(
  AppDeps deps,
  AppConfigModel config,
  int? dossierId, {
  Future<bool> Function(BuildContext context)? ensureSignedIn,
  AppShellBarBuilder? navBar,
}) => CapturePage(
  ensureSignedIn: ensureSignedIn,
  navBar: navBar,
  // Khách: lưu ảnh vào máy ngay khi chụp, nút User mở cài đặt và mời đăng nhập.
  options: CaptureOptions(
    settings: deps.captureSettings,
    gallery: deps.session.isGuest ? deps.gallery : null,
  ),
  onAccount: (context) => Navigator.pushNamed(
    context,
    deps.session.isGuest ? AppRoutes.guestSettings : AppRoutes.account,
  ),
  controller: CaptureController(
    // AI kiểm từng ảnh vừa chụp; khách chưa đăng nhập thì không gọi máy chủ.
    checks: deps.session.isGuest
        ? null
        : PhotoChecks(ApiPhotoCheckRepository(deps.api)),
    repository: deps.dossiers,
    location: deps.location,
    maxPhotos: config.maxPhotos,
    minPhotos: config.minPhotos,
    maxVideos: config.maxVideos,
    dossierId: dossierId,
  ),
);

/// Trang đầu tiên của app.
const String initialRoute = AppRoutes.home;

/// Mở app luôn chỉ có trang gốc: bỏ route sâu trên địa chỉ web
/// (vd `/#/capture`, `/#/dossiers/5`) khi tải lại trang, để không chồng 2 khung.
List<Route<Object?>> buildInitialRoutes(AppDeps deps) => [
  buildRoute(deps, const RouteSettings(name: initialRoute)),
];
