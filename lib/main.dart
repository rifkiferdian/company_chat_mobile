import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/notifications/android_push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final pushEnabled = await initializeAndroidFirebase();
  runApp(MkChatApp(pushEnabled: pushEnabled));
}
