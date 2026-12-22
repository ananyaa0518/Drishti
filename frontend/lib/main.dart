import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'data/repositories/drishti_scope.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = DrishtiController.createApi();
  runApp(DrishtiApp(controller: controller));
}
