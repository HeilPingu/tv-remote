import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/app_catalog.dart';
import '../models/remote_key.dart';
import '../models/shortcut.dart';
import '../services/app_log.dart';
import 'tv_driver.dart';
import 'wake_on_lan.dart';

/// Samsung Tizen TVs (2016 and later).
///
/// - Buttons: secure WebSocket on port 8002 (TV shows an "Allow" popup once).
/// - Apps: HTTP API on port 8001.
/// - Power on: Wake-on-LAN.
class SamsungDriver extends TvDriver {
  SamsungDriver(super.tv, super.save);

  static const _keyCodes = {
    RemoteKey.power: 'KEY_POWER',
    RemoteKey.home: 'KEY_HOME',
    RemoteKey.back: 'KEY_RETURN',
    RemoteKey.up: 'KEY_UP',
    RemoteKey.down: 'KEY_DOWN',
    RemoteKey.left: 'KEY_LEFT',
    RemoteKey.right: 'KEY_RIGHT',
    RemoteKey.ok: 'KEY_ENTER',
    RemoteKey.volumeUp: 'KEY_VOLUP',
    RemoteKey.volumeDown: 'KEY_VOLDOWN',
    RemoteKey.mute: 'KEY_MUTE',
    RemoteKey.channelUp: 'KEY_CHUP',
    RemoteKey.channelDown: 'KEY_CHDOWN',
    RemoteKey.source: 'KEY_SOURCE',
    RemoteKey.play: 'KEY_PLAY',
    RemoteKey.pause: 'KEY_PAUSE',
    RemoteKey.rewind: 'KEY_REWIND',
    RemoteKey.fastForward: 'KEY_FF',
    RemoteKey.menu: 'KEY_MENU',
    RemoteKey.info: 'KEY_INFO',
    RemoteKey.guide: 'KEY_GUIDE',
    RemoteKey.num0: 'KEY_0',
    RemoteKey.num1: 'KEY_1',
    RemoteKey.num2: 'KEY_2',
    RemoteKey.num3: 'KEY_3',
    RemoteKey.num4: 'KEY_4',
    RemoteKey.num5: 'KEY_5',
    RemoteKey.num6: 'KEY_6',
    RemoteKey.num7: 'KEY_7',
    RemoteKey.num8: 'KEY_8',
    RemoteKey.num9: 'KEY_9',
  };

  WebSocket? _socket;
  Completer<List<Shortcut>>? _appsRequest;
  Timer? _pollTimer;
  bool _polling = false;
  bool _wasConnected = false; // for reconnecting after a drop
  int _reconnectTries = 0;
  bool _imeActive = false; // the TV's on-screen keyboard is open
  bool _volumeErrorLogged = false;

  void _log(String m) => AppLog.add('Samsung', m);

  String get _httpBase => 'http://${tv.ip}:8001/api/v2';

  @override
  bool get isConnected =>
      _socket != null && _socket!.readyState == WebSocket.open;

  // ── Connection ──

  @override
  Future<void> connect() async {
    await disconnect();
    setStatus('Connecting to ${tv.name}…');
    _log('Connecting to ${tv.ip}:8002 (token saved: ${tv.data['token'] != null})');

    final appName = base64Encode(utf8.encode('Ad-free Remote'));
    final token = tv.data['token'] as String?;
    var url =
        'wss://${tv.ip}:8002/api/v2/channels/samsung.remote.control?name=$appName';
    if (token != null) url += '&token=$token';

    // The TV uses a self-signed certificate: accept it, only for the TV's IP.
    final client = HttpClient()
      ..badCertificateCallback = (cert, host, port) => host == tv.ip;

    try {
      final socket = await WebSocket.connect(url, customClient: client)
          .timeout(const Duration(seconds: 30));
      if (disposed) {
        socket.close();
        return;
      }
      _socket = socket;
      setStatus('Accept the popup on the TV if it appears…');

      socket.listen(
        _onMessage,
        onDone: () {
          if (_socket != socket) return; // we closed it ourselves
          _log('The TV closed the connection '
              '(code ${socket.closeCode}, ${socket.closeReason})');
          _onDropped();
        },
        onError: (e) {
          if (_socket != socket) return;
          _log('Connection error: $e');
          _onDropped();
        },
      );
    } catch (e) {
      _log('Could not connect: $e');
      setStatus('Could not connect (is the TV on?)');
    }
  }

  /// The TV dropped an established connection: try again a few times.
  void _onDropped() {
    _socket = null;
    _stopPolling();
    if (!_wasConnected || disposed || _reconnectTries >= 3) {
      setStatus('Disconnected');
      return;
    }
    _reconnectTries++;
    setStatus('Connection lost, reconnecting…');
    Future.delayed(const Duration(seconds: 2), () {
      if (!disposed && _socket == null) connect();
    });
  }

  @override
  Future<void> disconnect() async {
    _stopPolling();
    final old = _socket;
    _socket = null;
    await old?.close();
  }

  // ── What's on: volume and open app, checked every few seconds ──

  void _startPolling() {
    _pollTimer?.cancel();
    _poll();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) => _poll());
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    setVolume(null);
    setCurrentApp(null);
  }

  Future<void> _poll() async {
    if (_polling || disposed || !isConnected) return;
    _polling = true;
    try {
      await Future.wait([_pollVolume(), _pollApp()]);
    } finally {
      _polling = false;
    }
  }

  Future<void> _pollVolume() async {
    try {
      final level = await _upnp('GetVolume', 'CurrentVolume');
      final mute = await _upnp('GetMute', 'CurrentMute');
      final value = int.tryParse(level ?? '');
      if (value != null) setVolume(TvVolume(value, 100, mute == '1'));
    } catch (e) {
      // This TV doesn't share its volume: show nothing.
      if (!_volumeErrorLogged) {
        _volumeErrorLogged = true;
        _log('Volume not available: $e');
      }
    }
  }

  /// Asks the TV's media renderer (UPnP, port 9197) for a value.
  Future<String?> _upnp(String action, String tag) async {
    final body = '<?xml version="1.0" encoding="utf-8"?>'
        '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" '
        's:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">'
        '<s:Body><u:$action xmlns:u="urn:schemas-upnp-org:service:RenderingControl:1">'
        '<InstanceID>0</InstanceID><Channel>Master</Channel>'
        '</u:$action></s:Body></s:Envelope>';
    final bytes = utf8.encode(body);
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 3);
    try {
      final request = await client.postUrl(
          Uri.parse('http://${tv.ip}:9197/upnp/control/RenderingControl1'));
      request.headers.set('Content-Type', 'text/xml; charset="utf-8"');
      request.headers.set('SOAPACTION',
          '"urn:schemas-upnp-org:service:RenderingControl:1#$action"');
      request.contentLength = bytes.length;
      request.add(bytes);
      final response =
          await request.close().timeout(const Duration(seconds: 4));
      final text = await response.transform(utf8.decoder).join();
      return RegExp('<$tag>(.*?)</$tag>').firstMatch(text)?.group(1);
    } finally {
      client.close();
    }
  }

  /// Checks which of this TV's shortcuts is on screen.
  Future<void> _pollApp() async {
    final apps = List.of(tv.shortcuts);
    if (apps.isEmpty) return;
    final visible = await Future.wait(apps.map((app) async {
      try {
        final body =
            await _httpGet('$_httpBase/applications/${app.appId}', timeout: 3);
        final data = jsonDecode(body);
        return data is Map && data['visible'] == true;
      } catch (_) {
        return false;
      }
    }));
    String? open;
    for (var i = 0; i < apps.length; i++) {
      if (visible[i]) open = apps[i].name;
    }
    setCurrentApp(open);
  }

  void _onMessage(dynamic message) {
    final data = jsonDecode(message as String) as Map<String, dynamic>;
    final event = data['event'];
    if (event != 'ed.installedApp.get') {
      final raw = message as String;
      final short = raw.length > 300 ? '${raw.substring(0, 300)}…' : raw;
      final hidden =
          short.replaceAll(RegExp(r'"token":"[^"]*"'), r'"token":"…"');
      _log('TV says: $hidden');
    }

    if (event == 'ms.remote.imeStart') _imeActive = true;
    if (event == 'ms.remote.imeEnd') _imeActive = false;

    if (event == 'ms.channel.connect') {
      _wasConnected = true;
      _reconnectTries = 0;
      final newToken = data['data']?['token'];
      if (newToken != null) {
        tv.data['token'] = newToken.toString();
        save();
      }
      _fetchMac();
      setStatus('Connected to ${tv.name} ✓');
      _startPolling();
    } else if (event == 'ms.channel.unauthorized') {
      setStatus('Refused on the TV');
    } else if (event == 'ed.installedApp.get') {
      final list = (data['data']?['data'] as List?) ?? [];
      final apps = list.map((a) {
        final m = Map<String, dynamic>.from(a as Map);
        return Shortcut(
          name: m['name'].toString(),
          appId: m['appId'].toString(),
          appType: (m['app_type'] as num?)?.toInt() ?? 2,
        );
      }).toList();
      final request = _appsRequest;
      if (request != null && !request.isCompleted) request.complete(apps);
      _appsRequest = null;
    }
  }

  /// The TV's MAC address, needed for Wake-on-LAN.
  Future<void> _fetchMac() async {
    try {
      final body = await _httpGet('$_httpBase/');
      final mac = jsonDecode(body)['device']?['wifiMac'];
      _log('MAC address: $mac');
      if (mac is String && mac.contains(':') && mac != tv.mac) {
        tv.mac = mac;
        await save();
      }
    } catch (e) {
      _log('Could not read the MAC address: $e');
    }
  }

  // ── Commands ──

  @override
  Future<void> sendKey(RemoteKey key) async {
    if (!isConnected) throw NotConnectedException();
    final code = _keyCodes[key];
    if (code == null) return;
    if (key == RemoteKey.volumeUp ||
        key == RemoteKey.volumeDown ||
        key == RemoteKey.mute) {
      // Update the volume bar soon after.
      Future.delayed(const Duration(milliseconds: 600), _poll);
    }
    _socket!.add(jsonEncode({
      'method': 'ms.remote.control',
      'params': {
        'Cmd': 'Click',
        'DataOfCmd': code,
        'Option': 'false',
        'TypeOfRemote': 'SendRemoteKey',
      },
    }));
  }

  @override
  Future<void> sendText(String text, String previous) async {
    if (!isConnected) throw NotConnectedException();
    final imeOpen = _imeActive ? 'yes' : 'no';
    _log('Typing ${text.length} characters (TV keyboard open: $imeOpen)');
    // Samsung replaces the whole text of the TV's search box.
    _socket!.add(jsonEncode({
      'method': 'ms.remote.control',
      'params': {
        'Cmd': base64Encode(utf8.encode(text)),
        'DataOfCmd': 'base64',
        'TypeOfRemote': 'SendInputString',
      },
    }));
  }

  @override
  Future<void> submitText() async {
    if (!isConnected) throw NotConnectedException();
    _socket!.add(jsonEncode({
      'method': 'ms.remote.control',
      'params': {'TypeOfRemote': 'SendInputEnd'},
    }));
  }

  @override
  Future<void> launchApp(Shortcut app) async {
    // Method 1: the HTTP API (works on more TVs).
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 4);
      final request =
          await client.postUrl(Uri.parse('$_httpBase/applications/${app.appId}'));
      final response = await request.close();
      await response.drain<void>();
      client.close();
      _log('Open ${app.name} (${app.appId}): HTTP ${response.statusCode}');
      if (response.statusCode >= 200 && response.statusCode < 300) return;
    } catch (e) {
      _log('Open ${app.name} over HTTP failed: $e');
    }

    // Method 2: through the remote connection.
    if (!isConnected) throw NotConnectedException();
    _socket!.add(jsonEncode({
      'method': 'ms.channel.emit',
      'params': {
        'event': 'ed.apps.launch',
        'to': 'host',
        'data': {
          'appId': app.appId,
          'action_type': app.appType == 4 ? 'NATIVE_LAUNCH' : 'DEEP_LINK',
        },
      },
    }));
  }

  @override
  Future<void> wake() async {
    final mac = tv.mac;
    if (mac == null) {
      _log('Wake: no MAC address saved yet');
      throw Exception('TV MAC unknown — connect once while the TV is on.');
    }
    setStatus('Waking up ${tv.name}…');
    _log('Wake: sending Wake-on-LAN to $mac for 12 seconds');

    // From deep standby the TV can take a while to wake its Wi-Fi:
    // keep sending for a few seconds, then try to connect several times.
    for (var i = 0; i < 12 && !disposed && !isConnected; i++) {
      await sendWakeOnLan(mac, tv.ip);
      await Future.delayed(const Duration(seconds: 1));
    }
    for (var attempt = 1; attempt <= 5 && !disposed; attempt++) {
      setStatus('Waking up ${tv.name}… ($attempt/5)');
      await connect();
      if (isConnected) {
        _log('Wake: connected after attempt $attempt');
        return;
      }
      await Future.delayed(const Duration(seconds: 3));
    }
    _log('Wake: the TV did not answer');
    setStatus("${tv.name} didn't wake up");
  }

  // ── Finding installed apps ──

  /// Combines two methods:
  /// 1) asking the TV for its app list (many 2020+ TVs ignore this),
  /// 2) checking every app in the catalog one by one over HTTP.
  @override
  Future<List<Shortcut>> discoverApps() async {
    // Is the TV reachable at all? (If it's off, don't waste time scanning.)
    try {
      await _httpGet('$_httpBase/', timeout: 4);
    } catch (_) {
      throw Exception('TV not reachable');
    }

    final results = await Future.wait([_askTvForApps(), _scanCatalog()]);

    final byId = <String, Shortcut>{};
    for (final app in [...results[0], ...results[1]]) {
      byId.putIfAbsent(app.appId, () => app);
    }
    return byId.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<List<Shortcut>> _askTvForApps() async {
    if (!isConnected) return [];
    final request = Completer<List<Shortcut>>();
    _appsRequest = request;
    _socket!.add(jsonEncode({
      'method': 'ms.channel.emit',
      'params': {'event': 'ed.installedApp.get', 'to': 'host'},
    }));
    return request.future
        .timeout(const Duration(seconds: 4), onTimeout: () => <Shortcut>[]);
  }

  Future<List<Shortcut>> _scanCatalog() async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 3)
      ..maxConnectionsPerHost = 6; // don't flood the TV

    Future<Shortcut?> check(CatalogApp app) async {
      for (final id in app.samsungIds) {
        try {
          final request = await client
              .getUrl(Uri.parse('$_httpBase/applications/$id'));
          final response =
              await request.close().timeout(const Duration(seconds: 5));
          final body = await response.transform(utf8.decoder).join();
          if (response.statusCode == 200) {
            final data = jsonDecode(body);
            if (data is Map && data['id'] != null) {
              // Use the name the TV reports, it's always the right one.
              final tvName = data['name']?.toString();
              return Shortcut(
                name: (tvName == null || tvName.isEmpty) ? app.name : tvName,
                appId: id,
              );
            }
          }
        } catch (_) {
          // Not installed (or not this ID): try the next one.
        }
      }
      return null;
    }

    final found = await Future.wait(
        appCatalog.where((a) => a.samsungIds.isNotEmpty).map(check));
    client.close();
    return found.whereType<Shortcut>().toList();
  }

  // ── Helpers ──

  Future<String> _httpGet(String url, {int timeout = 5}) async {
    final client = HttpClient()
      ..connectionTimeout = Duration(seconds: timeout);
    try {
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      return await response.transform(utf8.decoder).join();
    } finally {
      client.close();
    }
  }
}
