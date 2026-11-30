import 'package:flutter/services.dart';

/// Lets the phone's physical volume buttons control the TV.
///
/// The Android side (MainActivity.kt) catches the buttons while the app is
/// open and [enabled], and tells us here instead of changing the phone's
/// own volume.
class VolumeKeys {
  static const _channel = MethodChannel('tv_remote/volume_keys');

  /// Called with true for "volume up", false for "volume down".
  static void Function(bool up)? onPressed;

  static bool _initialized = false;
  static bool? _lastEnabled;

  static void init() {
    if (_initialized) return;
    _initialized = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'up') onPressed?.call(true);
      if (call.method == 'down') onPressed?.call(false);
    });
  }

  /// Turns the catching on or off (off = buttons work normally on the phone).
  static Future<void> setEnabled(bool enabled) async {
    if (_lastEnabled == enabled) return;
    _lastEnabled = enabled;
    try {
      await _channel.invokeMethod('setEnabled', enabled);
    } catch (_) {
      // Not available (e.g. on iPhone): the phone buttons stay normal.
    }
  }
}
