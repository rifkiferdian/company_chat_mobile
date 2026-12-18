import 'package:material_ui/material_ui.dart';

import '../features/auth/presentation/login_page.dart';
import 'theme.dart';

class MkChatApp extends StatelessWidget {
  const MkChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MK Chat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const LoginPage(),
    );
  }
}
