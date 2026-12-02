import 'shortcut.dart';

/// The kinds of TV the app can talk to.
enum TvType { samsung, androidTv, roku, lg }

extension TvTypeLabel on TvType {
  String get label => switch (this) {
        TvType.samsung => 'Samsung',
        TvType.androidTv => 'Android / Google TV',
        TvType.roku => 'Roku',
        TvType.lg => 'LG (webOS)',
      };
}

/// A saved TV.
class Tv {
  Tv({
    required this.name,
    required this.ip,
    this.type = TvType.samsung,
    this.mac,
    Map<String, dynamic>? data,
    List<Shortcut>? shortcuts,
  })  : data = data ?? {},
        shortcuts = shortcuts ?? [];

  String name;
  String ip;
  TvType type;
  String? mac; // needed to wake the TV up

  /// Things only one kind of TV needs (e.g. the Samsung "Allow" token).
  Map<String, dynamic> data;

  List<Shortcut> shortcuts;

  Map<String, dynamic> toJson() => {
        'name': name,
        'ip': ip,
        'type': type.name,
        'mac': mac,
        'data': data,
        'shortcuts': shortcuts.map((s) => s.toJson()).toList(),
      };

  factory Tv.fromJson(Map<String, dynamic> j) {
    final data = Map<String, dynamic>.from((j['data'] as Map?) ?? {});
    // Older versions of the app stored the Samsung token directly.
    if (j['token'] != null) data['token'] = j['token'];

    return Tv(
      name: j['name'] as String,
      ip: j['ip'] as String,
      type: TvType.values.firstWhere(
        (t) => t.name == j['type'],
        orElse: () => TvType.samsung,
      ),
      mac: j['mac'] as String?,
      data: data,
      shortcuts: ((j['shortcuts'] as List?) ?? [])
          .map((s) => Shortcut.fromJson(Map<String, dynamic>.from(s as Map)))
          .toList(),
    );
  }
}
