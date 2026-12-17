import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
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
        openSite: int.tryParse(Uri.base.queryParameters['site'] ?? ''),
      ),
    ),
  );
}
