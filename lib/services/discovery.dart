import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/tv.dart';

/// A TV found on the Wi-Fi.
class FoundTv {
  FoundTv(this.ip, this.type, this.name);

  final String ip;
  final TvType type;
  final String name;
}

bool _isPrivate(String ip) =>
    ip.startsWith('192.168.') ||
    ip.startsWith('10.') ||
    RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(ip);

/// The phone's address on the Wi-Fi (e.g. 192.168.1.23), or null.
Future<String?> phoneWifiIp() async {
  final interfaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
    includeLoopback: false,
  );
  // Prefer the Wi-Fi interface ("wlan0" on Android).
  for (final i in interfaces) {
    if (i.name.toLowerCase().startsWith('wlan')) {
      for (final a in i.addresses) {
        if (_isPrivate(a.address)) return a.address;
      }
    }
  }
  for (final i in interfaces) {
    for (final a in i.addresses) {
      if (_isPrivate(a.address)) return a.address;
    }
  }
  return null;
}

/// Checks every address on the Wi-Fi (x.x.x.1 to x.x.x.254) for the
/// "doors" (ports) that Samsung and Android / Google TVs keep open.
/// Takes a few seconds.
Future<void> findTvs({
  required void Function(FoundTv tv) onFound,
  void Function(double progress)? onProgress,
}) async {
  final myIp = await phoneWifiIp();
  if (myIp == null) {
    throw Exception('The phone is not connected to a Wi-Fi network');
  }
  final prefix = myIp.substring(0, myIp.lastIndexOf('.'));
  final hosts = [
    for (var i = 1; i <= 254; i++)
      if ('$prefix.$i' != myIp) '$prefix.$i',
  ];

  var next = 0;
  var done = 0;
  Future<void> worker() async {
    while (true) {
      final index = next++;
      if (index >= hosts.length) return;
      final tv = await _probe(hosts[index]);
      done++;
      onProgress?.call(done / hosts.length);
      if (tv != null) onFound(tv);
    }
  }

  // 48 addresses at a time.
  await Future.wait(List.generate(48, (_) => worker()));
}

Future<bool> _isOpen(String ip, int port) async {
  try {
    final socket = await Socket.connect(ip, port,
        timeout: const Duration(milliseconds: 600));
    socket.destroy();
    return true;
  } catch (_) {
    return false;
  }
}

Future<FoundTv?> _probe(String ip) async {
  final open = await Future.wait([
    _isOpen(ip, 8001), // Samsung
    _isOpen(ip, 6467), // Android / Google TV
    _isOpen(ip, 8060), // Roku
    _isOpen(ip, 3001), // LG webOS (secure)
    _isOpen(ip, 3000), // LG webOS (older)
  ]);
  if (open[0]) {
    return FoundTv(ip, TvType.samsung, await _samsungName(ip) ?? 'Samsung TV');
  }
  if (open[1]) {
    return FoundTv(
        ip, TvType.androidTv, await _castName(ip) ?? 'Android / Google TV');
  }
  if (open[2]) {
    return FoundTv(ip, TvType.roku, await _rokuName(ip) ?? 'Roku');
  }
  if (open[3] || open[4]) {
    // Some LG TVs have Chromecast built-in and tell their name there.
    return FoundTv(ip, TvType.lg, await _castName(ip) ?? 'LG TV');
  }
  return null;
}

/// Roku devices tell their name in /query/device-info (XML).
Future<String?> _rokuName(String ip) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
  try {
    final request =
        await client.getUrl(Uri.parse('http://$ip:8060/query/device-info'));
    final response =
        await request.close().timeout(const Duration(seconds: 3));
    final xml = await response.transform(utf8.decoder).join();
    for (final tag in ['user-device-name', 'friendly-device-name', 'model-name']) {
      final m = RegExp('<$tag>([^<]+)</$tag>').firstMatch(xml);
      if (m != null && m.group(1)!.trim().isNotEmpty) return m.group(1)!.trim();
    }
    return null;
  } catch (_) {
    return null;
  } finally {
    client.close();
  }
}

Future<Map<String, dynamic>?> _getJson(String url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
  try {
    final request = await client.getUrl(Uri.parse(url));
    final response =
        await request.close().timeout(const Duration(seconds: 3));
    final body = await response.transform(utf8.decoder).join();
    final data = jsonDecode(body);
    return data is Map ? Map<String, dynamic>.from(data) : null;
  } catch (_) {
    return null;
  } finally {
    client.close();
  }
}

/// Samsung TVs tell their name on port 8001, e.g. "[TV] Samsung 5 Series".
Future<String?> _samsungName(String ip) async {
  final data = await _getJson('http://$ip:8001/api/v2/');
  final name = (data?['device']?['name'] ?? data?['name'])?.toString();
  return name?.replaceFirst('[TV] ', '').trim();
}

/// Android / Google TVs with Chromecast built-in tell their name here.
Future<String?> _castName(String ip) async {
  final data =
      await _getJson('http://$ip:8008/setup/eureka_info?params=name');
  final name = data?['name']?.toString().trim();
  return (name == null || name.isEmpty) ? null : name;
}
