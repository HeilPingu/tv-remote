import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/app_catalog.dart';
import '../models/remote_key.dart';
import '../models/shortcut.dart';
import '../services/app_log.dart';
import 'android_tv/connection.dart';
import 'android_tv/identity.dart';
import 'android_tv/protobuf.dart';
import 'tv_driver.dart';
import 'wake_on_lan.dart';

/// Android TV and Google TV (TCL, Sony, Philips, Hisense, Xiaomi, Chromecast…)
///
/// Uses the same protocol as Google's own remote ("Android TV Remote v2"):
/// - Pairing on port 6467: the TV shows a 6-character code you type in.
/// - Remote on port 6466: buttons, volume, power, opening apps.
/// Both are TLS connections where the app shows its own certificate.
class AndroidTvDriver extends TvDriver {
  AndroidTvDriver(super.tv, super.save);

  static const _pairingPort = 6467;
  static const _remotePort = 6466;
  static const _features = 622; // what this remote supports (bit flags)

  // Android key codes (android.view.KeyEvent).
  static const _keyCodes = {
    RemoteKey.home: 3,
    RemoteKey.back: 4,
    RemoteKey.up: 19,
    RemoteKey.down: 20,
    RemoteKey.left: 21,
    RemoteKey.right: 22,
    RemoteKey.ok: 23,
    RemoteKey.volumeUp: 24,
    RemoteKey.volumeDown: 25,
    RemoteKey.power: 26,
    RemoteKey.mute: 164,
    RemoteKey.channelUp: 166,
    RemoteKey.channelDown: 167,
    RemoteKey.source: 178,
    RemoteKey.play: 126,
    RemoteKey.pause: 127,
    RemoteKey.rewind: 89,
    RemoteKey.fastForward: 90,
    RemoteKey.menu: 82,
    RemoteKey.info: 165,
    RemoteKey.guide: 172,
    RemoteKey.num0: 7,
    RemoteKey.num1: 8,
    RemoteKey.num2: 9,
    RemoteKey.num3: 10,
    RemoteKey.num4: 11,
    RemoteKey.num5: 12,
    RemoteKey.num6: 13,
    RemoteKey.num7: 14,
    RemoteKey.num8: 15,
    RemoteKey.num9: 16,
  };

  bool? _screenOn; // from the TV's "RemoteStart" messages
  int _reconnectTries = 0;

  void _log(String m) => AppLog.add('AndroidTV', m);

  ClientIdentity? _identity;
  FramedConnection? _remote;
  bool _ready = false;
  bool _needsPairing = false;

  FramedConnection? _pairing;
  ({Uint8List modulus, Uint8List exponent})? _serverKey;

  bool get _paired => tv.data['paired'] == true;

  @override
  bool get isConnected => _ready && _remote != null && !_remote!.closed;

  @override
  bool get needsPairing => _needsPairing;

  @override
  String? get shortcutsHint =>
      "Android / Google TVs don't say which apps are installed: "
      'tick the ones this TV has.';

  @override
  String get manualAppIdLabel => 'App package (e.g. com.netflix.ninja)';

  Future<SecurityContext> _securityContext() async {
    final id = _identity ??= await ClientIdentity.loadOrCreate();
    return SecurityContext(withTrustedRoots: false)
      ..useCertificateChainBytes(utf8.encode(id.certPem))
      ..usePrivateKeyBytes(utf8.encode(id.keyPem));
  }

  // ── Remote connection ──

  @override
  Future<void> connect() async {
    await disconnect();

    if (!_paired) {
      _needsPairing = true;
      setStatus('Not paired yet: tap "Pair with TV"');
      return;
    }

    setStatus('Connecting to ${tv.name}…');
    _log('Connecting to ${tv.ip}:$_remotePort');
    try {
      final context = await _securityContext();
      final socket = await SecureSocket.connect(
        tv.ip,
        _remotePort,
        context: context,
        onBadCertificate: (_) => true, // the TV's certificate is self-signed
        timeout: const Duration(seconds: 8),
      );
      if (disposed) {
        socket.destroy();
        return;
      }

      final conn = FramedConnection(socket);
      _remote = conn;
      conn.onMessage = _onRemoteMessage;
      conn.onClosed = () {
        if (_remote != conn) return;
        final wasReady = _ready;
        _ready = false;
        _log('The TV closed the connection (was ready: $wasReady)');
        if (wasReady) {
          // Dropped after working fine: reconnect by itself.
          _remote = null;
          if (!disposed && _reconnectTries < 3) {
            _reconnectTries++;
            setStatus('Connection lost, reconnecting…');
            Future.delayed(const Duration(seconds: 2), () {
              if (!disposed && _remote == null) connect();
            });
          } else {
            setStatus('Disconnected');
          }
        } else {
          // Closed before the setup finished: the TV probably doesn't
          // recognise us any more.
          _needsPairing = true;
          setStatus('The TV closed the connection. Try pairing again.');
        }
      };
      setStatus('Waiting for the TV…');
    } on HandshakeException catch (e) {
      _log('Secure connection refused: $e');
      _needsPairing = true;
      setStatus('The TV refused the connection. Try pairing again.');
    } catch (e) {
      _log('Could not connect: $e');
      setStatus('Could not connect (is the TV on?)');
    }
  }

  /// A friendly name for an Android package ("com.netflix.ninja" → Netflix).
  String _appName(String package) {
    for (final app in appCatalog) {
      if (app.androidIds.contains(package)) return app.name;
    }
    for (final s in tv.shortcuts) {
      if (s.appId == package) return s.name;
    }
    if (package.contains('launcher')) return 'Home';
    if (package.contains('tv.settings')) return 'Settings';
    return package;
  }

  @override
  Future<void> disconnect() async {
    setVolume(null);
    setCurrentApp(null);
    final old = _remote;
    _remote = null;
    _ready = false;
    await old?.close();
    await _closePairing();
  }

  void _send(ProtoWriter message) => _remote?.send(message.toBytes());

  void _onRemoteMessage(Uint8List data) {
    final ProtoMessage msg;
    try {
      msg = ProtoMessage.decode(data);
    } catch (e) {
      _log('Could not read a message from the TV (${data.length} bytes): $e');
      return;
    }
    if (!msg.has(8)) _log('TV says: ${msg.describe()}'); // skip pings

    if (msg.has(1)) {
      // RemoteConfigure: the TV introduces itself, we answer with our info.
      _send(ProtoWriter()
        ..message(
          1,
          ProtoWriter()
            ..int32(1, _features)
            ..message(
              2,
              ProtoWriter()
                ..string(1, 'Ad-free Remote') // model
                ..string(2, 'Flutter') // vendor
                ..int32(3, 1)
                ..string(4, '1')
                ..string(5, 'atvremote') // package name
                ..string(6, '1.0.0'), // version
            ),
        ));
    } else if (msg.has(2)) {
      // RemoteSetActive: last setup step.
      _send(ProtoWriter()..message(2, ProtoWriter()..int32(1, _features)));
      _ready = true;
      _needsPairing = false;
      _reconnectTries = 0;
      setStatus('Connected to ${tv.name} ✓');
    } else if (msg.has(8)) {
      // Ping: must answer or the TV disconnects us.
      final value = msg.messageField(8)?.intField(1) ?? 0;
      _send(ProtoWriter()..message(9, ProtoWriter()..int32(1, value)));
    } else if (msg.has(20)) {
      // RemoteImeKeyInject: tells us which app is on screen.
      final package = msg.messageField(20)?.messageField(1)?.stringField(12);
      if (package != null && package.isNotEmpty) {
        setCurrentApp(_appName(package));
      }
    } else if (msg.has(50)) {
      // RemoteSetVolumeLevel: the TV's volume.
      final v = msg.messageField(50);
      final max = v?.intField(6);
      if (v != null && max != null && max > 0) {
        setVolume(TvVolume(v.intField(7) ?? 0, max, v.intField(8) == 1));
      }
    } else if (msg.has(40)) {
      // RemoteStart: tells us if the screen is on or in standby.
      final on = (msg.messageField(40)?.intField(1) ?? 0) == 1;
      _screenOn = on;
      if (_ready) {
        setStatus(on ? 'Connected to ${tv.name} ✓' : '${tv.name} is in standby');
      }
    }
  }

  // ── Commands ──

  @override
  Future<void> sendKey(RemoteKey key) async {
    if (!isConnected) throw NotConnectedException();
    final code = _keyCodes[key];
    if (code == null) return;
    _send(ProtoWriter()
      ..message(
        10,
        ProtoWriter()
          ..int32(1, code)
          ..int32(2, 3), // 3 = short press
      ));
  }

  void _sendKeyCode(int code) {
    _send(ProtoWriter()
      ..message(
        10,
        ProtoWriter()
          ..int32(1, code)
          ..int32(2, 3), // short press
      ));
  }

  // Characters → Android key codes (like typing on a USB keyboard).
  static int? _codeForChar(String c) {
    const accents = {
      'à': 'a', 'á': 'a', 'è': 'e', 'é': 'e', 'ì': 'i', 'í': 'i',
      'ò': 'o', 'ó': 'o', 'ù': 'u', 'ú': 'u', 'ç': 'c', 'ñ': 'n',
    };
    var ch = c.toLowerCase();
    ch = accents[ch] ?? ch;
    final unit = ch.codeUnitAt(0);
    if (unit >= 97 && unit <= 122) return 29 + (unit - 97); // a-z
    if (unit >= 48 && unit <= 57) return 7 + (unit - 48); // 0-9
    const symbols = {
      ' ': 62, '.': 56, ',': 55, '-': 69, '@': 77, '/': 76, "'": 75,
      '=': 70, ';': 74, '[': 71, ']': 72, '+': 81, '#': 18, '*': 17,
    };
    return symbols[ch];
  }

  @override
  Future<void> sendText(String text, String previous) async {
    if (!isConnected) throw NotConnectedException();
    // Only send the difference: delete what changed, type the rest.
    var same = 0;
    while (same < text.length &&
        same < previous.length &&
        text[same] == previous[same]) {
      same++;
    }
    _log('Typing: ${previous.length - same} deletes, '
        '${text.length - same} characters');
    for (var i = 0; i < previous.length - same; i++) {
      _sendKeyCode(67); // delete
    }
    for (final c in text.substring(same).split('')) {
      final code = _codeForChar(c);
      if (code != null) _sendKeyCode(code);
    }
  }

  @override
  Future<void> submitText() async {
    if (!isConnected) throw NotConnectedException();
    _sendKeyCode(66); // enter
  }

  @override
  Future<void> powerOff() async {
    if (!isConnected) throw NotConnectedException();
    if (_screenOn == false) return; // already in standby
    _sendKeyCode(26);
  }

  @override
  Future<void> launchApp(Shortcut app) async {
    if (!isConnected) throw NotConnectedException();
    // Best: a link the app answers to (e.g. https://www.netflix.com/title).
    // Last resort: the package name through Google Play, which recent
    // Play Store versions often refuse (the TV then drops the connection).
    String? link;
    if (app.appId.contains('://')) {
      link = app.appId;
    } else {
      for (final known in appCatalog) {
        if (known.androidLink != null && known.androidIds.contains(app.appId)) {
          link = known.androidLink;
        }
      }
      link ??= 'market://launch?id=${app.appId}';
    }
    final target = link ?? 'market://launch?id=${app.appId}';
    _log('Open ${app.name}: $target');
    _send(ProtoWriter()..message(90, ProtoWriter()..string(1, target)));
  }

  @override
  Future<void> wake() async {
    // These TVs usually stay reachable in standby, so the power button
    // works while connected. If not, try Wake-on-LAN (if we know the MAC)
    // and reconnect.
    setStatus('Trying to reach ${tv.name}…');
    final mac = tv.mac;
    if (mac != null) await sendWakeOnLan(mac, tv.ip);
    await Future.delayed(Duration(seconds: mac != null ? 6 : 1));
    if (!disposed) await connect();
  }

  @override
  Future<List<Shortcut>> discoverApps() async {
    // No way to ask the TV, so offer every app we know.
    return [
      for (final app in appCatalog)
        if (app.androidIds.isNotEmpty)
          Shortcut(name: app.name, appId: app.androidIds.first),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  // ── Pairing ──

  Uint8List _pairingMessage(void Function(ProtoWriter) addContent) {
    final w = ProtoWriter()
      ..int32(1, 2) // protocol version
      ..int32(2, 200); // status OK
    addContent(w);
    return w.toBytes();
  }

  Future<ProtoMessage> _exchange(Uint8List message, int expectedField) async {
    final conn = _pairing;
    if (conn == null) throw Exception('Pairing was cancelled');
    conn.send(message);
    final reply = ProtoMessage.decode(await conn.next());
    final status = reply.intField(2);
    if (status != 200) {
      throw Exception(status == 402
          ? 'Wrong code'
          : 'The TV answered with an error ($status)');
    }
    if (!reply.has(expectedField)) {
      throw Exception('Unexpected answer from the TV');
    }
    return reply;
  }

  ProtoWriter get _hexEncoding => ProtoWriter()
    ..int32(1, 3) // HEXADECIMAL
    ..int32(2, 6); // 6 characters

  @override
  Future<void> startPairing() async {
    await disconnect();
    setStatus('Preparing… (the first time this takes a few seconds)');
    final context = await _securityContext();

    setStatus('Connecting to ${tv.name} for pairing…');
    final socket = await SecureSocket.connect(
      tv.ip,
      _pairingPort,
      context: context,
      onBadCertificate: (_) => true,
      timeout: const Duration(seconds: 8),
    );
    final der = socket.peerCertificate?.der;
    if (der == null) {
      socket.destroy();
      throw Exception('The TV sent no certificate');
    }
    _serverKey = rsaKeyFromCertificate(der);
    _pairing = FramedConnection(socket);

    // 1. "Hello, I'd like to pair"
    await _exchange(
      _pairingMessage((w) => w.message(
          10,
          ProtoWriter()
            ..string(1, 'atvremote')
            ..string(2, 'Ad-free Remote'))),
      11,
    );
    // 2. "I can type a 6-character hex code"
    await _exchange(
      _pairingMessage((w) => w.message(
          20,
          ProtoWriter()
            ..message(1, _hexEncoding)
            ..int32(3, 1))), // preferred role: input
      20,
    );
    // 3. "Let's do that" → the TV shows the code on screen.
    await _exchange(
      _pairingMessage((w) => w.message(
          30,
          ProtoWriter()
            ..message(1, _hexEncoding)
            ..int32(2, 1))), // our role: input
      31,
    );
    setStatus('Type the code shown on the TV');
  }

  @override
  Future<void> finishPairing(String code) async {
    final clean = code.trim().toUpperCase();
    if (!RegExp(r'^[0-9A-F]{6}$').hasMatch(clean)) {
      throw PairingCodeException(
          'The code has 6 characters (numbers 0-9 and letters A-F)');
    }
    final identity = _identity;
    final serverKey = _serverKey;
    if (identity == null || serverKey == null || _pairing == null) {
      throw Exception('Pairing was interrupted, start again');
    }

    final secret = pairingSecret(
      client: identity,
      serverModulus: serverKey.modulus,
      serverExponent: serverKey.exponent,
      code: clean,
    );
    if (secret == null) {
      throw PairingCodeException('Wrong code, check it and try again');
    }

    // 4. Send the secret → paired.
    await _exchange(
      _pairingMessage((w) => w.message(40, ProtoWriter()..bytes(1, secret))),
      41,
    );

    tv.data['paired'] = true;
    await save();
    _needsPairing = false;
    await _closePairing();
    await connect();
  }

  @override
  Future<void> cancelPairing() async {
    await _closePairing();
    setStatus('Pairing cancelled');
  }

  Future<void> _closePairing() async {
    final p = _pairing;
    _pairing = null;
    _serverKey = null;
    await p?.close();
  }
}
