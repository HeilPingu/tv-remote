import 'package:flutter/material.dart';

/// A theme the user can pick in Settings → Theme.
class ThemeOption {
  const ThemeOption(
    this.id,
    this.name,
    this.description,
    this.seed, {
    this.brightness = Brightness.dark,
    this.pureBlack = false,
  });

  final String id;
  final String name;
  final String description;
  final Color seed; // the main color; the rest is generated from it
  final Brightness brightness;
  final bool pureBlack; // OLED: black background saves battery

  /// The special theme that copies the phone's colors.
  bool get isPhone => id == phoneThemeId;

  ColorScheme get scheme {
    final s = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    return pureBlack ? s.copyWith(surface: Colors.black) : s;
  }

  ThemeData get theme => ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: pureBlack ? Colors.black : null,
      );
}

const phoneThemeId = 'phone';
const defaultThemeId = 'ocean';

// To add a theme, add a line here.
const List<ThemeOption> themeOptions = [
  ThemeOption(
    phoneThemeId,
    "Phone's colors",
    "Uses your phone's wallpaper colors and follows its light/dark mode "
        '(Android 12 and newer).',
    Colors.blue,
  ),
  ThemeOption('ocean', 'Ocean', 'Calm blue, dark.', Color(0xFF2196F3)),
  ThemeOption('oled', 'OLED black', 'Pure black background, saves battery.',
      Color(0xFF9E9E9E),
      pureBlack: true),
  ThemeOption('sunset', 'Sunset', 'Warm orange, dark.', Color(0xFFFF7043)),
  ThemeOption('forest', 'Forest', 'Deep green, dark.', Color(0xFF43A047)),
  ThemeOption('lavender', 'Lavender', 'Soft purple, dark.', Color(0xFF9575CD)),
  ThemeOption('crimson', 'Crimson', 'Bold red, dark.', Color(0xFFD32F2F)),
  ThemeOption('light', 'Light', 'Bright and clean.', Color(0xFF2196F3),
      brightness: Brightness.light),
];
