import 'dart:io';

import '../models/tv.dart';
import 'android_tv_driver.dart';
import 'lg_driver.dart';
import 'roku_driver.dart';
import 'samsung_driver.dart';
import 'tv_driver.dart';

/// Picks the right driver for a TV.
TvDriver createDriver(Tv tv, Future<void> Function() save) {
  return switch (tv.type) {
    TvType.samsung => SamsungDriver(tv, save),
    TvType.androidTv => AndroidTvDriver(tv, save),
    TvType.roku => RokuDriver(tv, save),
    TvType.lg => LgDriver(tv, save),
  };
}

/// Works out what kind of TV is at [ip] by checking which "doors" (ports)
/// are open. Returns null if nothing answers (TV off / wrong IP).
Future<TvType?> detectTvType(String ip) async {
  Future<bool> isOpen(int port) async {
    try {
      final socket =
          await Socket.connect(ip, port, timeout: const Duration(seconds: 3));
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  final results = await Future.wait([
    isOpen(8001), // Samsung
    isOpen(6467), // Android / Google TV pairing
    isOpen(8060), // Roku
    isOpen(3001), // LG webOS (secure)
    isOpen(3000), // LG webOS (older)
  ]);
  if (results[0]) return TvType.samsung;
  if (results[1]) return TvType.androidTv;
  if (results[2]) return TvType.roku;
  if (results[3] || results[4]) return TvType.lg;
  return null;
}
