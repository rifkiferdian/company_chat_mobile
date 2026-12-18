import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const orange = Color(0xFFF46B27);
  static const dark = Color(0xFF26211F);
  static const muted = Color(0xFF82756E);

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: orange),
    scaffoldBackgroundColor: const Color(0xFFFFF9F4),
  );
}
