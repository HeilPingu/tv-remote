import 'package:flutter/foundation.dart';

import '../models/remote_key.dart';
import '../models/shortcut.dart';
import '../models/tv.dart';

/// Thrown when a command needs a connection that isn't there.
class NotConnectedException implements Exception {}

/// The TV's volume (level from 0 to [max]).
class TvVolume {
  const TvVolume(this.level, this.max, this.muted);

  final int level;
  final int max;
  final bool muted;

  bool sameAs(TvVolume? other) =>
      other != null &&
      other.level == level &&
      other.max == max &&
      other.muted == muted;
}

/// Thrown when the pairing code is wrong (the user can try again).
class PairingCodeException implements Exception {
  PairingCodeException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// The "contract" every kind of TV follows.
///
/// The remote screen only talks to this class; each brand has its own
/// subclass (SamsungDriver, AndroidTvDriver, ...) that knows how to
/// actually talk to that TV.
abstract class TvDriver extends ChangeNotifier {
  TvDriver(this.tv, this.save);

  final Tv tv;

  /// Call this after changing [tv] (e.g. a new token) to save it.
  final Future<void> Function() save;

  String _status = 'Not connected';
  String get status => _status;

  bool _disposed = false;
  bool get disposed => _disposed;

  void setStatus(String value) {
    _status = value;
    if (!_disposed) notifyListeners();
  }

  // ── What's on (filled in by drivers that can tell) ──

  String? _currentApp;
  TvVolume? _volume;

  /// Name of the app open on the TV, if known.
  String? get currentApp => _currentApp;

  /// The TV's volume, if known.
  TvVolume? get volume => _volume;

  void setCurrentApp(String? app) {
    if (app == _currentApp) return;
    _currentApp = app;
    if (!_disposed) notifyListeners();
  }

  void setVolume(TvVolume? v) {
    if (v == null ? _volume == null : v.sameAs(_volume)) return;
    _volume = v;
    if (!_disposed) notifyListeners();
  }

  /// True when buttons can be sent right now.
  bool get isConnected;

  Future<void> connect();
  Future<void> disconnect();

  Future<void> sendKey(RemoteKey key);

  /// May throw [NotConnectedException].
  Future<void> launchApp(Shortcut app);

  /// Turn the TV on when it's off. May throw an Exception with a message.
  Future<void> wake();

  /// Apps found on this TV, to offer as shortcuts.
  /// Throws if the TV can't be reached.
  Future<List<Shortcut>> discoverApps();

  // ── Typing on the TV (keyboard / voice) ──

  /// Sends what's in the phone's text box to the TV's search box.
  /// [previous] is what was sent last time (some TVs need the difference).
  /// May throw [NotConnectedException].
  Future<void> sendText(String text, String previous) async =>
      throw UnsupportedError('Typing is not supported on this TV');

  /// "Enter" / "Search" after typing.
  Future<void> submitText() async {}

  /// Goes to a channel by number: presses the digits, then OK.
  Future<void> goToChannel(String number) async {
    if (!isConnected) throw NotConnectedException();
    const digits = [
      RemoteKey.num0, RemoteKey.num1, RemoteKey.num2, RemoteKey.num3,
      RemoteKey.num4, RemoteKey.num5, RemoteKey.num6, RemoteKey.num7,
      RemoteKey.num8, RemoteKey.num9,
    ];
    for (final c in number.split('')) {
      final d = int.tryParse(c);
      if (d == null) continue;
      await sendKey(digits[d]);
      await Future.delayed(const Duration(milliseconds: 250));
    }
    // OK confirms right away instead of waiting for the TV's own delay.
    await Future.delayed(const Duration(milliseconds: 400));
    await sendKey(RemoteKey.ok);
  }

  /// Turns the TV off (used by the sleep timer).
  Future<void> powerOff() => sendKey(RemoteKey.power);

  /// Text shown at the top of the shortcuts screen (optional).
  String? get shortcutsHint => null;

  /// Label of the "App ID" field when adding a shortcut by hand.
  String get manualAppIdLabel => 'App ID';

  // ── Pairing with a code (only some TVs need it) ──

  /// True when the TV must be paired before it can be used.
  bool get needsPairing => false;

  /// Starts pairing: the TV shows a code on screen.
  Future<void> startPairing() async {}

  /// Finishes pairing with the code from the TV screen.
  /// Throws [PairingCodeException] if the code is wrong.
  Future<void> finishPairing(String code) async {}

  Future<void> cancelPairing() async {}

  @override
  void dispose() {
    _disposed = true;
    disconnect();
    super.dispose();
  }
}
