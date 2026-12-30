import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_gate.dart';
import 'package:buildmap/app/appraisal_routes.dart';
import 'package:buildmap/app/capture_route.dart';
import 'package:buildmap/app/contractor_routes.dart';
import 'package:buildmap/app/feedback_prompt.dart';
import 'package:buildmap/app/guest_settings_route.dart';
import 'package:buildmap/app/guest_sign_in.dart';
import 'package:buildmap/app/login_route.dart';
import 'package:buildmap/app/support_routes.dart';
import 'package:buildmap/core/navigation/app_routes.dart';

import 'package:buildmap/features/account/account_controller.dart';
import 'package:buildmap/features/account/pages/account_page.dart';
import 'package:buildmap/features/account/pages/bank_page.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/login_link_model.dart';
import 'package:buildmap/features/auth/pages/register_contractor_page.dart';
import 'package:buildmap/features/auth/pages/register_page.dart';
import 'package:buildmap/features/auth/pages/register_personal_page.dart';
import 'package:buildmap/features/auth/pages/role_page.dart';
import 'package:buildmap/features/auth/register_contractor_controller.dart';
import 'package:buildmap/features/auth/register_personal_controller.dart';
import 'package:buildmap/features/contractor/pages/contractor_account_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_logo_page.dart';

import 'package:buildmap/features/dossier/dossier_detail_controller.dart';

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
      phone: settings.arguments is String ? settings.arguments! as String : '',
    ),
    ['register-role'] => RolePage(
      phone: switch (settings.arguments) {
        final String phone => phone,
        _ => '',
      },
    ),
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
    ['capture'] when deps.session.isGuest => CaptureRoute(
      deps: deps,
      config: config,
    ),
    ['guest-settings'] when deps.session.isGuest => guestSettingsPage(deps),
    ['public-sites', final id] when int.tryParse(id) != null => _publicSite(
      deps,
      PublicSiteController(deps.sites, int.parse(id)),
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
    ['support', ...] => supportPage(
      deps,
      Uri.parse(settings.name ?? '/'),
      settings.arguments,
    ),
    _ when isContractor => AppGate(deps: deps),
    // Hết phiên giữa chừng thì màn chụp được giữ lại: gửi thì mời đăng nhập lại.
    ['capture'] => CaptureRoute(deps: deps, config: config),
    ['dossiers', final id, 'capture'] when int.tryParse(id) != null =>
      CaptureRoute(deps: deps, config: config, dossierId: int.parse(id)),
    ['dossiers', final id] when int.tryParse(id) != null => Builder(
      builder: (context) => DossierPage(
        controller: DossierDetailController(
          deps.dossiers,
          int.parse(id),
          ensureSignedIn: _againAs(context, deps),
          aiWait: config.aiWait,
        ),
        config: config,
        extra: dossierAppraisal(deps, int.parse(id)),
      ),
    ),
    ['appraisals', final id, 'capture']
        when (deps.session.me?.user.canAppraise ?? false) &&
            int.tryParse(id) != null =>
      CaptureRoute(deps: deps, config: config, appraisedHouse: int.parse(id)),
    ['appraisals', ...] when deps.session.me?.user.canAppraise ?? false =>
      appraisalPage(deps, parts),
    ['payouts', final id] when int.tryParse(id) != null => PayoutPage(
      controller: IncomeController(() => deps.income.payout(int.parse(id))),
    ),
    ['income'] => IncomePage(
      controller: IncomeController(deps.income.income),
      config: config,
    ),
    ['account'] => AccountPage(
      session: deps.session,
      controller: AccountController(
        deps.account,
        deps.session,
        settings: deps.captureSettings,
        canSaveToDevice: deps.gallery.isSupported,
      ),
      location: deps.location,
      unsent: switch (settings.arguments) {
        final String unsent => unsent,
        _ => '',
      },
    ),
    ['account', 'bank'] => Builder(
      builder: (context) => BankPage(
        controller: AccountController(
          deps.account,
          deps.session,
          ensureSignedIn: _againAs(context, deps),
        ),
        banks: config.banks,
      ),
    ),
    _ => AppGate(deps: deps),
  };
}

/// Hết phiên khi đang ở trang: mời đăng nhập lại đúng người đã mở trang rồi gửi tiếp.
Future<bool> Function() _againAs(BuildContext context, AppDeps deps) {
  final ownerId = deps.session.me?.user.id;
  return () => signInAgain(context, deps, ownerId);
}

/// Nút Đăng nhập theo phiên hiện tại: đăng nhập xong thì ẩn, controller giữ nguyên.
Widget _publicSite(AppDeps deps, PublicSiteController controller) =>
    ListenableBuilder(
      listenable: deps.session,
      builder: (context, _) => PublicSitePage(
        controller: controller,
        openUrl: deps.openUrl,
        onLogin: deps.session.isGuest
            ? () => unawaited(Navigator.pushNamed(context, AppRoutes.login))
            : null,
      ),
    );

/// Màn chụp của CTV (`/capture`, `/dossiers/<id>/capture`) và nhà thầu (`/nt/.../capture`):
/// hết phiên không đóng, để ảnh chưa gửi còn nguyên và gửi tiếp sau khi đăng nhập lại.
bool keepsUnsentCapture(String? name) =>
    switch (Uri.parse(name ?? '/').pathSegments) {
      ['capture'] || ['nt', 'capture'] => true,
      ['dossiers', final id, 'capture'] ||
      [
        'nt',
        'projects' || 'sites',
        final id,
        'capture',
      ] => int.tryParse(id) != null,
      _ => false,
    };

/// Trang giữ lại khi hết phiên (không phải tự đăng xuất): màn chụp, trang hồ sơ, trang ngân hàng,
/// để ảnh, chữ đã gõ còn nguyên; gửi thì mời đăng nhập lại.
bool keepsOnExpiry(String? name) =>
    keepsUnsentCapture(name) ||
    switch (Uri.parse(name ?? '/').pathSegments) {
      ['dossiers', final id] => int.tryParse(id) != null,
      ['account', 'bank'] => true,
      _ => false,
    };

/// Trang đầu tiên của app.
const String initialRoute = AppRoutes.home;

/// Mở app luôn chỉ có trang gốc: bỏ route sâu trên địa chỉ web
/// (vd `/#/capture`, `/#/dossiers/5`) khi tải lại trang, để không chồng 2 khung.
List<Route<Object?>> buildInitialRoutes(AppDeps deps) => [
  buildRoute(deps, const RouteSettings(name: initialRoute)),
];
