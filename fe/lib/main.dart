import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(BuildMapApp(deps: AppDeps()));
}
