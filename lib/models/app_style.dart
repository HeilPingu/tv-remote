import 'package:flutter/material.dart';

/// Color and icon of a shortcut tile.
class AppStyle {
  const AppStyle(this.background, this.foreground, this.icon);

  final Color background;
  final Color foreground;
  final IconData icon;
}

// Matched against the shortcut name (whole words, not case sensitive).
// To style a new app, add a line here.
const Map<String, AppStyle> _styles = {
  'netflix': AppStyle(Color(0xFFE50914), Colors.white, Icons.movie),
  'prime video': AppStyle(Color(0xFF00A8E1), Colors.white, Icons.movie),
  'disney': AppStyle(Color(0xFF113CCF), Colors.white, Icons.auto_awesome),
  'hbo': AppStyle(Color(0xFF0B1FD6), Colors.white, Icons.movie_filter),
  'now': AppStyle(Color(0xFF00A69C), Colors.white, Icons.live_tv),
  'raiplay': AppStyle(Color(0xFF0A6EBD), Colors.white, Icons.live_tv),
  'mediaset': AppStyle(Color(0xFF1E2A78), Colors.white, Icons.live_tv),
  'youtube music': AppStyle(Color(0xFFFF0000), Colors.white, Icons.music_note),
  'youtube': AppStyle(Color(0xFFFF0000), Colors.white, Icons.play_arrow),
  'apple tv': AppStyle(Color(0xFF111111), Colors.white, Icons.movie),
  'apple music': AppStyle(Color(0xFFFA2D48), Colors.white, Icons.music_note),
  'paramount': AppStyle(Color(0xFF0064FF), Colors.white, Icons.landscape),
  'discovery': AppStyle(Color(0xFF0028FF), Colors.white, Icons.explore),
  'dazn': AppStyle(Color(0xFF111111), Color(0xFFF8FF13), Icons.sports_soccer),
  'crunchyroll': AppStyle(Color(0xFFF47521), Colors.white, Icons.animation),
  'pluto': AppStyle(Color(0xFF2B2B2B), Color(0xFFFFF200), Icons.tv),
  'plex': AppStyle(Color(0xFF1F1F1F), Color(0xFFE5A00D), Icons.video_library),
  'kodi': AppStyle(Color(0xFF17B2E7), Colors.white, Icons.video_library),
  'twitch': AppStyle(Color(0xFF9146FF), Colors.white, Icons.videogame_asset),
  'tiktok': AppStyle(Color(0xFF111111), Colors.white, Icons.music_video),
  'red bull': AppStyle(Color(0xFF1B2A5B), Colors.white, Icons.sports_motorsports),
  'spotify': AppStyle(Color(0xFF1DB954), Colors.black, Icons.music_note),
  'amazon music': AppStyle(Color(0xFF25D1DA), Colors.black, Icons.music_note),
  'deezer': AppStyle(Color(0xFFA238FF), Colors.white, Icons.music_note),
  'xbox': AppStyle(Color(0xFF107C10), Colors.white, Icons.sports_esports),
  'geforce': AppStyle(Color(0xFF76B900), Colors.black, Icons.sports_esports),
  'internet': AppStyle(Color(0xFF455A64), Colors.white, Icons.language),
  'browser': AppStyle(Color(0xFF455A64), Colors.white, Icons.language),
  'gallery': AppStyle(Color(0xFF00897B), Colors.white, Icons.photo_library),
  'smartthings': AppStyle(Color(0xFF15BFFF), Colors.white, Icons.home),
};

// Longest names first, so "youtube music" wins over "youtube".
final List<String> _keysByLength = _styles.keys.toList()
  ..sort((a, b) => b.length.compareTo(a.length));

AppStyle styleForApp(String name) {
  final n = name.toLowerCase();
  for (final key in _keysByLength) {
    if (RegExp('\\b${RegExp.escape(key)}\\b').hasMatch(n)) {
      return _styles[key]!;
    }
  }
  // Unknown app: a calm color that's always the same for the same name.
  final hue = (n.codeUnits.fold<int>(0, (a, b) => a * 31 + b) % 360).abs();
  return AppStyle(
    HSLColor.fromAHSL(1, hue.toDouble(), 0.45, 0.35).toColor(),
    Colors.white,
    Icons.live_tv,
  );
}
