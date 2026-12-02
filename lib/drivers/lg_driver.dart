import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/remote_key.dart';
import '../models/shortcut.dart';
import '../services/app_log.dart';
import 'tv_driver.dart';
import 'wake_on_lan.dart';

/// LG TVs with webOS (2014 and later).
///
/// - Main connection: WebSocket on port 3001 (secure, newer TVs) or 3000.
///   The first time, the TV asks "Allow this device?"; then it gives a
///   "client key" so it won't ask again.
/// - Buttons: a second WebSocket (the "pointer input socket").
/// - Apps, volume, typing, power off: requests on the main connection.
/// - Power on: Wake-on-LAN ("Turn on via Wi-Fi" must be on in the TV).
class LgDriver extends TvDriver {
  LgDriver(super.tv, super.save);

  static const _buttons = {
    RemoteKey.home: 'HOME',
    RemoteKey.back: 'BACK',
    RemoteKey.up: 'UP',
    RemoteKey.down: 'DOWN',
    RemoteKey.left: 'LEFT',
    RemoteKey.right: 'RIGHT',
    RemoteKey.ok: 'ENTER',
    RemoteKey.volumeUp: 'VOLUMEUP',
    RemoteKey.volumeDown: 'VOLUMEDOWN',
    RemoteKey.mute: 'MUTE',
    RemoteKey.channelUp: 'CHANNELUP',
    RemoteKey.channelDown: 'CHANNELDOWN',
    RemoteKey.source: 'INPUT_HUB',
    RemoteKey.play: 'PLAY',
    RemoteKey.pause: 'PAUSE',
    RemoteKey.rewind: 'REWIND',
    RemoteKey.fastForward: 'FASTFORWARD',
    RemoteKey.menu: 'MENU',
    RemoteKey.info: 'INFO',
    RemoteKey.guide: 'GUIDE',
    RemoteKey.num0: '0',
    RemoteKey.num1: '1',
    RemoteKey.num2: '2',
    RemoteKey.num3: '3',
    RemoteKey.num4: '4',
    RemoteKey.num5: '5',
    RemoteKey.num6: '6',
    RemoteKey.num7: '7',
    RemoteKey.num8: '8',
    RemoteKey.num9: '9',
  };

  WebSocket? _main;
  WebSocket? _input;
  bool _ready = false;
  int _nextId = 1;
  final Map<String, Completer<Map<String, dynamic>>> _pending = {};
  final Map<String, void Function(Map<String, dynamic>)> _subscriptions = {};
  Completer<Map<String, dynamic>>? _registration;
  Map<String, String> _appNames = {};

  void _log(String m) => AppLog.add('LG', m);

  @override
  bool get isConnected =>
      _ready && _main != null && _main!.readyState == WebSocket.open;

  HttpClient _insecureClient() =>
      HttpClient()..badCertificateCallback = (cert, host, port) => host == tv.ip;

  // ── Connection ──

  @override
  Future<void> connect() async {
    await disconnect();
    setStatus('Connecting to ${tv.name}…');

    // Newer TVs only accept the secure port, older ones only the plain one.
    WebSocket? socket;
    for (final url in ['wss://${tv.ip}:3001', 'ws://${tv.ip}:3000']) {
      try {
        _log('Connecting to $url');
        socket = await WebSocket.connect(url, customClient: _insecureClient())
            .timeout(const Duration(seconds: 6));
        break;
      } catch (e) {
        _log('$url failed: $e');
      }
    }
    if (socket == null) {
      setStatus('Could not connect (is the TV on?)');
      return;
    }
    if (disposed) {
      socket.close();
      return;
    }
    _main = socket;
    final main = socket;
    main.listen(
      _onMessage,
      onDone: () {
        if (_main != main) return;
        _log('The TV closed the connection');
        _ready = false;
        setStatus('Disconnected');
      },
      onError: (e) => _log('Connection error: $e'),
    );

    try {
      await _register(signed: true);
    } catch (e) {
      _log('Signed registration failed ($e), trying unsigned');
      try {
        await _register(signed: false);
      } catch (e) {
        _log('Registration failed: $e');
        setStatus('The TV refused the connection: $e');
        return;
      }
    }

    try {
      await _openInputSocket();
    } catch (e) {
      _log('Could not open the button connection: $e');
    }
    _ready = true;
    setStatus('Connected to ${tv.name} ✓');

    _fetchMac();
    _loadAppNames();
    _subscribe('ssap://audio/getVolume', _onVolume);
    _subscribe(
        'ssap://com.webos.applicationManager/getForegroundAppInfo', _onApp);
  }

  @override
  Future<void> disconnect() async {
    _ready = false;
    final main = _main;
    final input = _input;
    _main = null;
    _input = null;
    for (final c in _pending.values) {
      if (!c.isCompleted) c.completeError(NotConnectedException());
    }
    _pending.clear();
    _subscriptions.clear();
    await main?.close();
    await input?.close();
    setVolume(null);
    setCurrentApp(null);
  }

  Future<void> _register({required bool signed}) async {
    final payload = _registrationPayload(signed: signed);
    final key = tv.data['clientKey'] as String?;
    if (key != null) payload['client-key'] = key;

    final done = Completer<Map<String, dynamic>>();
    _registration = done;
    _main!.add(jsonEncode(
        {'type': 'register', 'id': 'register_0', 'payload': payload}));
    if (key == null) setStatus('Accept the request on the TV…');

    // Up to a minute: the user may need to find the TV remote to say yes.
    final reply = await done.future.timeout(const Duration(seconds: 60));
    final newKey = reply['client-key'];
    if (newKey is String && newKey != key) {
      tv.data['clientKey'] = newKey;
      await save();
    }
    _log('Registered');
  }

  void _onMessage(dynamic raw) {
    final Map<String, dynamic> msg;
    try {
      msg = Map<String, dynamic>.from(jsonDecode(raw as String) as Map);
    } catch (_) {
      return;
    }
    final id = msg['id']?.toString();
    final type = msg['type'];
    final payload = Map<String, dynamic>.from((msg['payload'] as Map?) ?? {});

    if (id == 'register_0') {
      final reg = _registration;
      if (reg == null || reg.isCompleted) return;
      if (type == 'registered') {
        reg.complete(payload);
      } else if (type == 'error') {
        reg.completeError(Exception(msg['error'] ?? 'refused'));
      }
      // type "response" with pairingType PROMPT: still waiting for the user.
      return;
    }

    if (type == 'error') _log('Error for $id: ${msg['error']}');

    final sub = _subscriptions[id];
    if (sub != null) {
      sub(payload);
      return;
    }
    final pending = _pending.remove(id);
    if (pending != null && !pending.isCompleted) {
      if (type == 'error') {
        pending.completeError(Exception(msg['error']));
      } else {
        pending.complete(payload);
      }
    }
  }

  Future<Map<String, dynamic>> _request(String uri,
      [Map<String, dynamic>? payload]) {
    final main = _main;
    if (main == null || main.readyState != WebSocket.open) {
      return Future.error(NotConnectedException());
    }
    final id = 'req_${_nextId++}';
    final c = Completer<Map<String, dynamic>>();
    _pending[id] = c;
    main.add(jsonEncode({
      'type': 'request',
      'id': id,
      'uri': uri,
      if (payload != null) 'payload': payload,
    }));
    return c.future.timeout(const Duration(seconds: 6), onTimeout: () {
      _pending.remove(id);
      throw TimeoutException('No answer for $uri');
    });
  }

  void _subscribe(String uri, void Function(Map<String, dynamic>) onUpdate) {
    final main = _main;
    if (main == null) return;
    final id = 'sub_${_nextId++}';
    _subscriptions[id] = onUpdate;
    main.add(jsonEncode({'type': 'subscribe', 'id': id, 'uri': uri}));
  }

  Future<void> _openInputSocket() async {
    final reply = await _request(
        'ssap://com.webos.service.networkinput/getPointerInputSocket');
    final path = reply['socketPath']?.toString();
    if (path == null) throw Exception('no socket path');
    _input = await WebSocket.connect(path, customClient: _insecureClient())
        .timeout(const Duration(seconds: 6));
  }

  // ── What's on ──

  void _onVolume(Map<String, dynamic> p) {
    final status = p['volumeStatus'] is Map
        ? Map<String, dynamic>.from(p['volumeStatus'] as Map)
        : p;
    final level = (status['volume'] as num?)?.toInt();
    final muted = status['muteStatus'] == true || status['muted'] == true;
    final max = (status['maxVolume'] as num?)?.toInt() ?? 100;
    if (level != null) setVolume(TvVolume(level, max, muted));
  }

  void _onApp(Map<String, dynamic> p) {
    final id = p['appId']?.toString();
    if (id == null || id.isEmpty) return;
    if (id.contains('livetv')) {
      setCurrentApp('Live TV');
    } else {
      setCurrentApp(_appNames[id] ?? id);
    }
  }

  Future<void> _fetchMac() async {
    try {
      final info = await _request(
          'ssap://com.webos.service.connectionmanager/getinfo');
      String? mac;
      for (final key in ['wiredInfo', 'wifiInfo']) {
        final part = info[key];
        if (part is Map && part['macAddress'] is String) {
          mac = part['macAddress'] as String;
          if (key == 'wiredInfo' && (part['ipAddress'] ?? '') == tv.ip) break;
          if (key == 'wifiInfo') break;
        }
      }
      _log('MAC address: $mac');
      if (mac != null && mac.contains(':') && mac != tv.mac) {
        tv.mac = mac;
        await save();
      }
    } catch (e) {
      _log('Could not read the MAC address: $e');
    }
  }

  Future<void> _loadAppNames() async {
    try {
      final apps = await discoverApps();
      _appNames = {for (final a in apps) a.appId: a.name};
    } catch (_) {}
  }

  // ── Commands ──

  @override
  Future<void> sendKey(RemoteKey key) async {
    if (!isConnected) throw NotConnectedException();
    if (key == RemoteKey.power) {
      await powerOff();
      return;
    }
    final name = _buttons[key];
    if (name == null) return;
    final input = _input;
    if (input == null || input.readyState != WebSocket.open) {
      // Try to reopen the button connection once.
      await _openInputSocket();
    }
    _input?.add('type:button\nname:$name\n\n');
  }

  @override
  Future<void> powerOff() async {
    if (!isConnected) throw NotConnectedException();
    await _request('ssap://system/turnOff');
  }

  @override
  Future<void> wake() async {
    final mac = tv.mac;
    if (mac == null) {
      throw Exception('TV MAC unknown — connect once while the TV is on.');
    }
    setStatus('Waking up ${tv.name}…');
    for (var i = 0; i < 10 && !disposed; i++) {
      await sendWakeOnLan(mac, tv.ip);
      await Future.delayed(const Duration(seconds: 1));
    }
    for (var attempt = 1; attempt <= 5 && !disposed; attempt++) {
      setStatus('Waking up ${tv.name}… ($attempt/5)');
      await connect();
      if (isConnected) return;
      await Future.delayed(const Duration(seconds: 3));
    }
    setStatus("${tv.name} didn't wake up");
  }

  @override
  Future<void> launchApp(Shortcut app) async {
    if (!isConnected) throw NotConnectedException();
    _log('Open ${app.name} (${app.appId})');
    await _request('ssap://system.launcher/launch', {'id': app.appId});
  }

  @override
  Future<List<Shortcut>> discoverApps() async {
    if (!isConnected) throw Exception('TV not reachable');
    final reply = await _request(
        'ssap://com.webos.applicationManager/listLaunchPoints');
    final points = (reply['launchPoints'] as List?) ?? [];
    final apps = <Shortcut>[
      for (final p in points)
        if (p is Map && p['id'] != null)
          Shortcut(
            name: (p['title'] ?? p['id']).toString(),
            appId: p['id'].toString(),
          ),
    ];
    return apps
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  // ── Typing (LG's own keyboard accepts text from remote apps) ──

  @override
  Future<void> sendText(String text, String previous) async {
    if (!isConnected) throw NotConnectedException();
    var same = 0;
    while (same < text.length &&
        same < previous.length &&
        text[same] == previous[same]) {
      same++;
    }
    final deletes = previous.length - same;
    if (deletes > 0) {
      await _request('ssap://com.webos.service.ime/deleteCharacters',
          {'count': deletes});
    }
    final added = text.substring(same);
    if (added.isNotEmpty) {
      await _request('ssap://com.webos.service.ime/insertText',
          {'text': added, 'replace': 0});
    }
  }

  @override
  Future<void> submitText() async {
    if (!isConnected) throw NotConnectedException();
    await _request('ssap://com.webos.service.ime/sendEnterKey');
  }

  // ── The registration "manifest" LG TVs expect (same as LG's own app) ──

  static const _signature =
      'eyJhbGdvcml0aG0iOiJSU0EtU0hBMjU2Iiwia2V5SWQiOiJ0ZXN0LXNpZ25pbm'
      'ctY2VydCIsInNpZ25hdHVyZVZlcnNpb24iOjF9.hrVRgjCwXVvE2OOSpDZ58hR'
      '+59aFNwYDyjQgKk3auukd7pcegmE2CzPCa0bJ0ZsRAcKkCTJrWo5iDzNhMBWRy'
      'aMOv5zWSrthlf7G128qvIlpMT0YNY+n/FaOHE73uLrS/g7swl3/qH/BGFG2Hu4'
      'RlL48eb3lLKqTt2xKHdCs6Cd4RMfJPYnzgvI4BNrFUKsjkcu+WD4OO2A27Pq1n'
      '50cMchmcaXadJhGrOqH5YmHdOCj5NSHzJYrsW0HPlpuAx/ECMeIZYDh6RMqaFM'
      '2DXzdKX9NmmyqzJ3o/0lkk/N97gfVRLW5hA29yeAwaCViZNCP8iC9aO0q9fQoj'
      'oa7NQnAtw==';

  static const _permissions = [
    'LAUNCH', 'LAUNCH_WEBAPP', 'APP_TO_APP', 'CLOSE', 'TEST_OPEN',
    'TEST_PROTECTED', 'CONTROL_AUDIO', 'CONTROL_DISPLAY',
    'CONTROL_INPUT_JOYSTICK', 'CONTROL_INPUT_MEDIA_RECORDING',
    'CONTROL_INPUT_MEDIA_PLAYBACK', 'CONTROL_INPUT_TV', 'CONTROL_POWER',
    'CONTROL_TV_SCREEN', 'READ_APP_STATUS', 'READ_CURRENT_CHANNEL',
    'READ_INPUT_DEVICE_LIST', 'READ_NETWORK_STATE', 'READ_RUNNING_APPS',
    'READ_TV_CHANNEL_LIST', 'WRITE_NOTIFICATION_TOAST', 'READ_POWER_STATE',
    'READ_COUNTRY_INFO', 'CONTROL_INPUT_TEXT', 'CONTROL_MOUSE_AND_KEYBOARD',
    'READ_INSTALLED_APPS', 'READ_SETTINGS',
  ];

  static const _signedPermissions = [
    'TEST_SECURE', 'CONTROL_INPUT_TEXT', 'CONTROL_MOUSE_AND_KEYBOARD',
    'READ_INSTALLED_APPS', 'READ_LGE_SDX', 'READ_NOTIFICATIONS', 'SEARCH',
    'WRITE_SETTINGS', 'WRITE_NOTIFICATION_ALERT', 'CONTROL_POWER',
    'READ_CURRENT_CHANNEL', 'READ_RUNNING_APPS', 'READ_UPDATE_INFO',
    'UPDATE_FROM_REMOTE_APP', 'READ_LGE_TV_INPUT_EVENTS',
    'READ_TV_CURRENT_TIME',
  ];

  /// Newer TVs reject the signed manifest: then we send the plain one.
  static Map<String, dynamic> _registrationPayload({required bool signed}) {
    final manifest = <String, dynamic>{
      'appVersion': '1.1',
      'manifestVersion': 1,
    };
    if (signed) {
      manifest['permissions'] = _permissions;
      manifest['signatures'] = [
        {'signature': _signature, 'signatureVersion': 1}
      ];
      manifest['signed'] = {
        'appId': 'com.lge.test',
        'created': '20140509',
        'localizedAppNames': {
          '': 'LG Remote App',
          'ko-KR': '리모컨 앱',
          'zxx-XX': 'ЛГ Rэмotэ AПП',
        },
        'localizedVendorNames': {'': 'LG Electronics'},
        'permissions': _signedPermissions,
        'serial': '2f930e2d2cfe083771f68e4fe7bb07',
        'vendorId': 'com.lge',
      };
    } else {
      manifest['permissions'] =
          ({..._permissions, ..._signedPermissions}.toList()..sort());
    }
    return {
      'forcePairing': false,
      'pairingType': 'PROMPT',
      'manifest': manifest,
    };
  }
}
