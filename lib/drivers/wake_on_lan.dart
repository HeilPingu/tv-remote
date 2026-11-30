import 'dart:io';

/// Sends a Wake-on-LAN "magic packet" (6x 0xFF + the MAC repeated 16 times)
/// to wake up a TV in deep standby. Works for any brand that supports it.
Future<void> sendWakeOnLan(String mac, String ip) async {
  final macBytes = mac
      .split(RegExp('[:-]'))
      .map((h) => int.parse(h, radix: 16))
      .toList();
  final packet = <int>[
    ...List.filled(6, 0xFF),
    for (var i = 0; i < 16; i++) ...macBytes,
  ];

  final parts = ip.split('.');
  final subnetBroadcast = '${parts[0]}.${parts[1]}.${parts[2]}.255';

  final udp = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
  udp.broadcastEnabled = true;
  for (var i = 0; i < 3; i++) {
    udp.send(packet, InternetAddress('255.255.255.255'), 9);
    udp.send(packet, InternetAddress(subnetBroadcast), 9);
    udp.send(packet, InternetAddress(ip), 9);
    await Future.delayed(const Duration(milliseconds: 300));
  }
  udp.close();
}
