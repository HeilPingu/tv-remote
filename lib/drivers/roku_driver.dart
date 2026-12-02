import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/remote_key.dart';
import '../models/shortcut.dart';
import '../services/app_log.dart';
import 'tv_driver.dart';
import 'wake_on_lan.dart';

/// Roku TVs and Roku sticks/boxes.
///
/// Roku's "External Control Protocol" is plain web addresses on port 8060:
/// POST /keypress/Home, POST /launch/12, GET /query/apps… No pairing needed.
/// The TV must allow it: Settings → System → Advanced system settings →
/// Control by mobile apps → Network access: Default (or Permissive).
class RokuDriver extends TvDriver {
  RokuDriver(super.tv, super.save);

  static const _keys = {
    RemoteKey.power: 'Power',
    RemoteKey.home: 'Home',
    RemoteKey.back: 'Back',
    RemoteKey.up: 'Up',
    RemoteKey.down: 'Down',
    RemoteKey.left: 'Left',
    RemoteKey.right: 'Right',
    RemoteKey.ok: 'Select',
    RemoteKey.volumeUp: 'VolumeUp',
    RemoteKey.volumeDown: 'VolumeDown',
    RemoteKey.mute: 'VolumeMute',
    RemoteKey.channelUp: 'ChannelUp',
    RemoteKey.channelDown: 'ChannelDown',
    RemoteKey.source: 'InputTuner',
    RemoteKey.play: 'Play',
    RemoteKey.pause: 'Play', // Roku's Play button toggles play/pause
    RemoteKey.rewind: 'Rev',
    RemoteKey.fastForward: 'Fwd',
    RemoteKey.menu: 'Info', // the * options button
    RemoteKey.info: 'Info',
    RemoteKey.num0: 'Lit_0',
    RemoteKey.num1: 'Lit_1',
    RemoteKey.num2: 'Lit_2',
    RemoteKey.num3: 'Lit_3',
    RemoteKey.num4: 'Lit_4',
    RemoteKey.num5: 'Lit_5',
    RemoteKey.num6: 'Lit_6',
    RemoteKey.num7: 'Lit_7',
    RemoteKey.num8: 'Lit_8',
    RemoteKey.num9: 'Lit_9',
  };

  bool _online = false;
  bool _screenOn = true;
  Timer? _pollTimer;
  bool _polling = false;
  Map<String, String> _appNames = {}; // app id → name

  String get _base => 'http://${tv.ip}:8060';

  void _log(String m) => AppLog.add('Roku', m);

  @override
  bool get isConnected => _online;

  // ── Talking to the Roku ──

  Future<(int, String)> _http(String method, String path,
      {int timeout = 4}) async {
    final client = HttpClient()
      ..connectionTimeout = Duration(seconds: timeout);
    try {
      final request = await client.openUrl(method, Uri.parse('$_base$path'));
      if (method == 'POST') request.contentLength = 0;
      final response =
          await request.close().timeout(Duration(seconds: timeout + 1));
      final body = await response.transform(utf8.decoder).join();
      return (response.statusCode, body);
    } finally {
      client.close();
    }
  }

  static String? _tag(String xml, String tag) =>
      RegExp('<$tag>([^<]*)</$tag>').firstMatch(xml)?.group(1)?.trim();

  static String _unescape(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&apos;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  // ── Connection ──

  @override
  Future<void> connect() async {
    setStatus('Connecting to ${tv.name}…');
    _log('Connecting to ${tv.ip}:8060');
    try {
      final (status, body) = await _http('GET', '/query/device-info');
      if (status == 403) {
        _online = false;
        _log('Refused (403): control by mobile apps is turned off');
        setStatus('The Roku refuses remote apps: on the TV go to Settings → '
            'System → Advanced system settings → Control by mobile apps → '
            'Network access: Default');
        return;
      }
      if (status != 200) throw Exception('HTTP $status');

      _online = true;
      _screenOn = _tag(body, 'power-mode') != 'DisplayOff';
      final mac = _tag(body, 'wifi-mac') ?? _tag(body, 'ethernet-mac');
      if (mac != null && mac.contains(':') && mac != tv.mac) {
        tv.mac = mac;
        await save();
      }
      _log('Connected (power: ${_tag(body, 'power-mode')}, MAC: $mac)');
      setStatus('Connected to ${tv.name} ✓');
      _loadAppNames();
      _startPolling();
    } catch (e) {
      _online = false;
      _log('Could not connect: $e');
      setStatus('Could not connect (is the TV on?)');
    }
  }

  @override
  Future<void> disconnect() async {
    _pollTimer?.cancel();
    _pollTimer = null;
    _online = false;
    setCurrentApp(null);
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) => _poll());
    _poll();
  }

  /// Checks every few seconds which app is open (and that the TV is there).
  Future<void> _poll() async {
    if (_polling || disposed) return;
    _polling = true;
    try {
      final (status, body) = await _http('GET', '/query/active-app', timeout: 3);
      if (status == 200) {
        final match = RegExp(r'<app[^>]*>([^<]*)</app>').firstMatch(body);
        final name = match == null ? null : _unescape(match.group(1)!.trim());
        setCurrentApp(name == null || name == 'Roku' ? 'Home' : name);
        if (!_online) {
          _online = true;
          setStatus('Connected to ${tv.name} ✓');
        }
      }
    } catch (_) {
      if (_online) {
        _online = false;
        setStatus('Disconnected');
      }
    } finally {
      _polling = false;
    }
  }

  // ── Commands ──

  Future<void> _press(String key) async {
    try {
      final (status, _) = await _http('POST', '/keypress/$key');
      if (status >= 400) _log('Key $key: HTTP $status');
    } catch (e) {
      _online = false;
      setStatus('Disconnected');
      throw NotConnectedException();
    }
  }

  @override
  Future<void> sendKey(RemoteKey key) async {
    if (!isConnected) throw NotConnectedException();
    final code = _keys[key];
    if (code == null) return;
    await _press(code);
  }

  @override
  Future<void> powerOff() async {
    if (!isConnected) throw NotConnectedException();
    if (!_screenOn) return;
    await _press('PowerOff');
  }

  @override
  Future<void> wake() async {
    setStatus('Waking up ${tv.name}…');
    _log('Wake: PowerOn key, then Wake-on-LAN');
    // Roku TVs in "fast TV start" standby still answer and accept PowerOn.
    try {
      await _http('POST', '/keypress/PowerOn', timeout: 3);
    } catch (_) {}
    final mac = tv.mac;
    if (mac != null) {
      for (var i = 0; i < 8 && !disposed; i++) {
        await sendWakeOnLan(mac, tv.ip);
        await Future.delayed(const Duration(seconds: 1));
      }
    }
    for (var attempt = 1; attempt <= 4 && !disposed; attempt++) {
      await connect();
      if (isConnected) {
        try {
          await _http('POST', '/keypress/PowerOn', timeout: 3);
        } catch (_) {}
        return;
      }
      await Future.delayed(const Duration(seconds: 3));
    }
    setStatus("${tv.name} didn't wake up");
  }

  @override
  Future<void> launchApp(Shortcut app) async {
    _log('Open ${app.name} (${app.appId})');
    try {
      final (status, _) = await _http('POST', '/launch/${app.appId}');
      if (status >= 400) throw Exception('HTTP $status');
    } on SocketException {
      throw NotConnectedException();
    }
  }

  // ── Typing ──

  @override
  Future<void> sendText(String text, String previous) async {
    if (!isConnected) throw NotConnectedException();
    var same = 0;
    while (same < text.length &&
        same < previous.length &&
        text[same] == previous[same]) {
      same++;
    }
    for (var i = 0; i < previous.length - same; i++) {
      await _press('Backspace');
    }
    for (final c in text.substring(same).split('')) {
      await _press('Lit_${Uri.encodeComponent(c)}');
    }
  }

  @override
  Future<void> submitText() async {
    if (!isConnected) throw NotConnectedException();
    await _press('Enter');
  }

  // ── Apps ──

  Future<List<Shortcut>> _installedApps() async {
    final (status, body) = await _http('GET', '/query/apps');
    if (status != 200) throw Exception('HTTP $status');
    final apps = <Shortcut>[];
    for (final m
        in RegExp(r'<app id="([^"]+)"[^>]*>([^<]*)</app>').allMatches(body)) {
      apps.add(Shortcut(name: _unescape(m.group(2)!.trim()), appId: m.group(1)!));
    }
    return apps;
  }

  Future<void> _loadAppNames() async {
    try {
      final apps = await _installedApps();
      _appNames = {for (final a in apps) a.appId: a.name};
    } catch (_) {}
  }

  @override
  Future<List<Shortcut>> discoverApps() async {
    try {
      final apps = await _installedApps();
      return apps
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } catch (_) {
      throw Exception('TV not reachable');
    }
  }

  /// Name of an app from its id (used by nothing else yet, kept for logs).
  String appName(String id) => _appNames[id] ?? id;
}
