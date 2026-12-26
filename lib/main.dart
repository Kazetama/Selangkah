import 'package:material_ui/material_ui.dart';

import 'data/app_controller.dart';
import 'data/models/app_settings.dart';
import 'pages/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SelangkahApp());
}

class SelangkahApp extends StatefulWidget {
  final AppController? controller;

  const SelangkahApp({super.key, this.controller});

  @override
  State<SelangkahApp> createState() => _SelangkahAppState();
}

class _SelangkahAppState extends State<SelangkahApp> {
  late final AppController _controller;
  late final bool _ownsController;
  late final ThemeData _lightTheme;
  late final ThemeData _darkTheme;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AppController();
    _lightTheme = ThemeData(
      colorSchemeSeed: Colors.teal,
      brightness: Brightness.light,
      useMaterial3: true,
    );
    _darkTheme = ThemeData(
      colorSchemeSeed: Colors.teal,
      brightness: Brightness.dark,
      useMaterial3: true,
    );
    if (_controller.loading) {
      _controller.init();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  ThemeMode _toThemeMode(AppThemePreference preference) {
    switch (preference) {
      case AppThemePreference.system:
        return ThemeMode.system;
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.dark:
        return ThemeMode.dark;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Hanya mendengarkan themeNotifier sehingga centang habit & update progres
    // tidak pernah memicu rebuild MaterialApp.
    return ValueListenableBuilder<AppThemePreference>(
      valueListenable: _controller.themeNotifier,
      builder: (context, themePref, child) {
        return MaterialApp(
          title: 'Selangkah',
          debugShowCheckedModeBanner: false,
          themeMode: _toThemeMode(themePref),
          theme: _lightTheme,
          darkTheme: _darkTheme,
          home: child,
        );
      },
      child: HomePage(controller: _controller),
    );
  }
}
