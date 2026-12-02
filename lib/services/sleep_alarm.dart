import 'dart:io';
import 'dart:ui';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../drivers/create_driver.dart';
import '../storage.dart';

/// The sleep timer, handled by Android itself.
///
/// A normal timer inside the app stops when Android pauses the app in the
/// background or the phone goes to sleep, so the TV never turned off.
/// An Android alarm wakes the phone at the right moment even if the app
/// is closed, and turns the TV off from the background.
class SleepAlarm {
  static const _alarmId = 4242;
  static const _tvKey = 'sleep_tv_ip';
  static const _atKey = 'sleep_at';

  static bool get supported => Platform.isAndroid;

  static Future<void> init() async {
    if (supported) await AndroidAlarmManager.initialize();
  }

  /// Schedules turning off the TV at [ip]. Returns false if it couldn't.
  static Future<bool> schedule(String ip, Duration after) async {
    if (!supported) return false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tvKey, ip);
    await prefs.setString(_atKey, DateTime.now().add(after).toIso8601String());
    try {
      return await AndroidAlarmManager.oneShot(
        after,
        _alarmId,
        sleepAlarmFired,
        exact: true,
        wakeup: true,
        allowWhileIdle: true,
        rescheduleOnReboot: false,
      );
    } catch (_) {
      return false;
    }
  }

  static Future<void> cancel() async {
    if (supported) {
      try {
        await AndroidAlarmManager.cancel(_alarmId);
      } catch (_) {}
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tvKey);
    await prefs.remove(_atKey);
  }

  /// When the pending timer goes off (null if none), e.g. after reopening
  /// the app.
  static Future<DateTime?> pendingAt() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final at = DateTime.tryParse(prefs.getString(_atKey) ?? '');
    if (at == null || at.isBefore(DateTime.now())) return null;
    return at;
  }
}

/// Runs in the background when the alarm goes off: connects to the TV and
/// turns it off. Must be a top-level function.
@pragma('vm:entry-point')
Future<void> sleepAlarmFired() async {
  DartPluginRegistrant.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final ip = prefs.getString(SleepAlarm._tvKey);
  await prefs.remove(SleepAlarm._tvKey);
  await prefs.remove(SleepAlarm._atKey);
  if (ip == null) return;

  final store = await TvStore.open();
  final matches = store.loadTvs().where((t) => t.ip == ip);
  if (matches.isEmpty) return;

  // Nothing is saved from here: the app itself owns the saved TVs.
  final driver = createDriver(matches.first, () async {});
  try {
    await driver.connect();
    for (var i = 0; i < 10 && !driver.isConnected; i++) {
      await Future.delayed(const Duration(seconds: 1));
    }
    await Future.delayed(const Duration(seconds: 1));
    if (driver.isConnected) await driver.powerOff();
    await Future.delayed(const Duration(seconds: 2));
  } catch (_) {
    // TV already off or unreachable: nothing to do.
  } finally {
    driver.dispose();
  }
}
