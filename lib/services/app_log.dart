import 'package:flutter/foundation.dart';

/// A small diary of what the app and the TV say to each other, to find
/// problems. Shown in Settings → Connection log, where it can be copied.
class AppLog {
  static final List<String> _lines = [];
  static const _maxLines = 500;

  static void add(String source, String message) {
    final t = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final line =
        '${two(t.hour)}:${two(t.minute)}:${two(t.second)} [$source] $message';
    _lines.add(line);
    if (_lines.length > _maxLines) {
      _lines.removeRange(0, _lines.length - _maxLines);
    }
    debugPrint(line);
  }

  static List<String> get lines => List.unmodifiable(_lines);

  static String get text => _lines.join('\n');

  static void clear() => _lines.clear();
}
