import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'core/settings_controller.dart';
import 'screens/home_screen.dart';
import 'services/player_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final settings = SettingsController();
  await settings.load();
  final player = PlayerController();

  runApp(NifiPlayerApp(settings: settings, player: player));
}

class NifiPlayerApp extends StatelessWidget {
  const NifiPlayerApp({
    super.key,
    required this.settings,
    required this.player,
  });

  final SettingsController settings;
  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        title: 'nifiplayer',
        debugShowCheckedModeBanner: false,
        themeMode: settings.themeMode,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: HomeScreen(settings: settings, player: player),
      ),
    );
  }
}
