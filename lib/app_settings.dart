import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/remote_layout.dart';
import 'models/theme_options.dart';

/// App-wide preferences: theme and button layout.
/// Screens listen to it and redraw when something changes.
class AppSettings extends ChangeNotifier {
  SharedPreferences? _prefs;

  String themeId = defaultThemeId;
  RemoteLayout layout = RemoteLayout.defaults();

  /// The phone's volume buttons control the TV (while the app is open).
  bool volumeKeys = true;

  /// Show the touchpad instead of the buttons.
  bool useTouchpad = false;

  /// Shortcuts as buttons inside the remote (true) or as tiles in their
  /// own section below it (false).
  bool shortcutsInRemote = false;

  /// Show the keyboard and microphone buttons.
  bool showTyping = true;

  /// Full mode: only the remote, nothing else on screen.
  bool fullMode = false;

  /// Language of the help guides (null = the phone's language).
  String? guideLanguage;

  ThemeOption get theme => themeOptions.firstWhere(
        (t) => t.id == themeId,
        orElse: () => themeOptions.firstWhere((t) => t.id == defaultThemeId),
      );

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    themeId = prefs.getString('theme') ?? defaultThemeId;
    volumeKeys = prefs.getBool('volume_keys') ?? true;
    useTouchpad = prefs.getBool('touchpad') ?? false;
    shortcutsInRemote = prefs.getBool('shortcuts_in_remote') ?? false;
    showTyping = prefs.getBool('show_typing') ?? true;
    fullMode = prefs.getBool('full_mode') ?? false;
    guideLanguage = prefs.getString('guide_language');
    final raw = prefs.getString('layout');
    if (raw != null) {
      try {
        layout = RemoteLayout.fromJson(
            Map<String, dynamic>.from(jsonDecode(raw) as Map));
      } catch (_) {
        layout = RemoteLayout.defaults(); // damaged data: start fresh
      }
    }
  }

  Future<void> setTheme(String id) async {
    themeId = id;
    notifyListeners();
    await _prefs?.setString('theme', id);
  }

  Future<void> setVolumeKeys(bool value) async {
    volumeKeys = value;
    notifyListeners();
    await _prefs?.setBool('volume_keys', value);
  }

  Future<void> setUseTouchpad(bool value) async {
    useTouchpad = value;
    notifyListeners();
    await _prefs?.setBool('touchpad', value);
  }

  Future<void> setShortcutsInRemote(bool value) async {
    shortcutsInRemote = value;
    notifyListeners();
    await _prefs?.setBool('shortcuts_in_remote', value);
  }

  Future<void> setShowTyping(bool value) async {
    showTyping = value;
    notifyListeners();
    await _prefs?.setBool('show_typing', value);
  }

  Future<void> setGuideLanguage(String value) async {
    guideLanguage = value;
    notifyListeners();
    await _prefs?.setString('guide_language', value);
  }

  Future<void> setFullMode(bool value) async {
    fullMode = value;
    notifyListeners();
    await _prefs?.setBool('full_mode', value);
  }

  /// Call after changing [layout].
  Future<void> saveLayout() async {
    notifyListeners();
    await _prefs?.setString('layout', jsonEncode(layout.toJson()));
  }
}

final appSettings = AppSettings();
