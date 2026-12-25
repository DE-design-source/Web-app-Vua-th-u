import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/device/push_tap.dart';
import 'package:buildmap/core/device/push_token.dart';
import 'package:buildmap/core/storage/install_id_store.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/core/storage/session_cache_store.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    BuildMapApp(
      deps: AppDeps(
        pendingMedia: const DevicePendingMediaStore(),
        sessionCache: const DeviceSessionCacheStore(),
        installId: const DeviceInstallIdStore(),
        pushTokens: FirebasePushTokenSource(),
        pushTaps: const FirebasePushTapSource(),
        openSite: int.tryParse(Uri.base.queryParameters['site'] ?? ''),
      ),
    ),
  );
}
