import 'remote_key.dart';

/// What sits in one spot of the remote: a button (power, volume…) or an
/// app shortcut (Netflix…), referred to by its name so it works on every
/// TV that has a shortcut with that name.
class PadItem {
  const PadItem.key(RemoteKey this.key) : app = null;
  const PadItem.app(String this.app) : key = null;

  final RemoteKey? key;
  final String? app;

  bool get isApp => app != null;

  String get label => app ?? key!.info.name;

  String encode() => app != null ? 'app:$app' : key!.name;

  static PadItem? decode(Object? raw) {
    if (raw is! String) return null;
    if (raw.startsWith('app:')) {
      final name = raw.substring(4);
      return name.isEmpty ? null : PadItem.app(name);
    }
    final key = RemoteKey.values.asNameMap()[raw];
    return key == null ? null : PadItem.key(key);
  }
}

/// Grid: buttons snap into cells. Free: buttons go anywhere.
enum LayoutMode { grid, free }

/// The free-mode canvas is this many times taller than it is wide.
const double freeCanvasAspect = 1.4;

/// A button in free mode. [x] and [y] are the button's centre, from 0 to 1
/// (fractions of the canvas width/height), so it fits any phone size.
class FreeButton {
  FreeButton(this.item, this.x, this.y, [this.size = 1.0]);

  PadItem item;
  double x;
  double y;
  double size;

  Map<String, dynamic> toJson() =>
      {'key': item.encode(), 'x': x, 'y': y, 'size': size};

  static FreeButton? fromJson(Map<String, dynamic> j) {
    final item = PadItem.decode(j['key']);
    if (item == null) return null;
    return FreeButton(
      item,
      (j['x'] as num).toDouble(),
      (j['y'] as num).toDouble(),
      (j['size'] as num?)?.toDouble() ?? 1.0,
    );
  }
}

/// Where the buttons of the remote are. Both layouts are kept, so you can
/// switch between them without losing either.
class RemoteLayout {
  RemoteLayout({
    required this.mode,
    required this.columns,
    required this.grid,
    required this.free,
    this.scale = 1.0,
  });

  LayoutMode mode;

  /// Size of all buttons (1.0 = normal). Smaller = the whole remote fits
  /// on the screen without scrolling.
  double scale;
  static const minScale = 0.5;
  static const maxScale = 1.3;
  int columns;
  List<PadItem?> grid; // null = empty cell
  List<FreeButton> free;

  static const _defaultColumns = 3;

  static List<PadItem?> defaultGrid() => [
        RemoteKey.power, RemoteKey.home, RemoteKey.back, //
        null, RemoteKey.up, null, //
        RemoteKey.left, RemoteKey.ok, RemoteKey.right, //
        null, RemoteKey.down, null, //
        RemoteKey.volumeDown, RemoteKey.mute, RemoteKey.volumeUp, //
        RemoteKey.channelDown, RemoteKey.source, RemoteKey.channelUp, //
      ].map<PadItem?>((k) => k == null ? null : PadItem.key(k)).toList();

  static List<FreeButton> defaultFree() {
    final g = defaultGrid();
    final rows = (g.length / _defaultColumns).ceil();
    return [
      for (var i = 0; i < g.length; i++)
        if (g[i] != null)
          FreeButton(
            g[i]!,
            ((i % _defaultColumns) + 0.5) / _defaultColumns,
            ((i ~/ _defaultColumns) + 0.5) / rows,
          ),
    ];
  }

  factory RemoteLayout.defaults() => RemoteLayout(
        mode: LayoutMode.grid,
        columns: _defaultColumns,
        grid: defaultGrid(),
        free: defaultFree(),
      );

  void resetGrid() {
    scale = 1.0;
    columns = _defaultColumns;
    grid = defaultGrid();
  }

  void resetFree() {
    scale = 1.0;
    free = defaultFree();
  }

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'columns': columns,
        'scale': scale,
        'grid': grid.map((k) => k?.encode()).toList(),
        'free': free.map((b) => b.toJson()).toList(),
      };

  factory RemoteLayout.fromJson(Map<String, dynamic> j) {
    return RemoteLayout(
      mode: LayoutMode.values.asNameMap()[j['mode']] ?? LayoutMode.grid,
      columns: (j['columns'] as num?)?.toInt() ?? _defaultColumns,
      scale: ((j['scale'] as num?)?.toDouble() ?? 1.0)
          .clamp(minScale, maxScale)
          .toDouble(),
      grid: ((j['grid'] as List?) ?? [])
          .map<PadItem?>(PadItem.decode)
          .toList(),
      free: ((j['free'] as List?) ?? [])
          .map((b) => FreeButton.fromJson(Map<String, dynamic>.from(b as Map)))
          .whereType<FreeButton>()
          .toList(),
    );
  }
}
