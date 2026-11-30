/// An app shortcut on the remote.
/// [appId] is whatever the TV needs to open the app:
/// a Samsung app ID, or an Android package name / link.
class Shortcut {
  Shortcut({
    required this.name,
    required this.appId,
    this.appType = 2,
    this.imagePath,
    this.imageIsIcon = false,
  });

  final String name;
  final String appId;
  final int appType; // Samsung only: 2 = normal app, 4 = built-in app

  /// Picture shown instead of the default colored tile (a file on the
  /// phone), or null for the colored tile.
  String? imagePath;

  /// True for a downloaded official icon (shown whole, centred),
  /// false for a photo from the gallery (fills the tile).
  bool imageIsIcon;

  Map<String, dynamic> toJson() => {
        'name': name,
        'appId': appId,
        'appType': appType,
        'imagePath': imagePath,
        'imageIsIcon': imageIsIcon,
      };

  factory Shortcut.fromJson(Map<String, dynamic> j) => Shortcut(
        name: j['name'] as String,
        appId: j['appId'] as String,
        appType: (j['appType'] as num?)?.toInt() ?? 2,
        imagePath: j['imagePath'] as String?,
        imageIsIcon: j['imageIsIcon'] as bool? ?? false,
      );
}
