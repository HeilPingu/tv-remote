// Ad-free TV remote
// Works with: Samsung (Tizen) TVs and Android / Google TVs.

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'services/sleep_alarm.dart';
import 'screens/remote_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appSettings.load();
  await SleepAlarm.init();
  runApp(const RemoteApp());
}

class RemoteApp extends StatelessWidget {
  const RemoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appSettings,
      builder: (context, _) => DynamicColorBuilder(
        builder: (phoneLight, phoneDark) {
          final option = appSettings.theme;

          if (option.isPhone) {
            // The phone's own colors (missing on older phones → blue).
            final Object? light = phoneLight;
            final Object? dark = phoneDark;
            final lightScheme = light is ColorScheme
                ? light
                : ColorScheme.fromSeed(seedColor: Colors.blue);
            final darkScheme = dark is ColorScheme
                ? dark
                : ColorScheme.fromSeed(
                    seedColor: Colors.blue,
                    brightness: Brightness.dark,
                  );
            return MaterialApp(
              title: 'TV Remote',
              debugShowCheckedModeBanner: false,
              theme: ThemeData(colorScheme: lightScheme),
              darkTheme: ThemeData(colorScheme: darkScheme),
              themeMode: ThemeMode.system,
              home: const RemoteScreen(),
            );
          }

          return MaterialApp(
            title: 'TV Remote',
            debugShowCheckedModeBanner: false,
            theme: option.theme,
            home: const RemoteScreen(),
          );
        },
      ),
    );
  }
}
