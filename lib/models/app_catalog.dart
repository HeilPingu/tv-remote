/// Apps the remote knows how to find and open.
///
/// [samsungIds]: Samsung app IDs. Some apps have several (they changed
/// over the years / by region); the first one the TV recognises is used.
///
/// [androidIds]: Android package names (the "id=" part of the app's
/// Google Play address).
///
/// [website]: the service's website, used to download its official icon.
///
/// To support a new app, add a line here.
class CatalogApp {
  const CatalogApp(
    this.name, {
    this.samsungIds = const [],
    this.androidIds = const [],
    this.androidLink,
    this.website,
  });

  final String name;
  final List<String> samsungIds;
  final List<String> androidIds;

  /// A link that opens the app on Android / Google TV. More reliable than
  /// the package name, which recent Google Play versions often refuse.
  final String? androidLink;
  final String? website;
}

const List<CatalogApp> appCatalog = [
  CatalogApp('Netflix',
      samsungIds: ['3201907018807', '11101200001', 'org.tizen.netflix-app'],
      androidIds: ['com.netflix.ninja'],
      androidLink: 'https://www.netflix.com/title',
      website: 'netflix.com'),
  CatalogApp('YouTube',
      samsungIds: ['111299001912', '9Ur5IzDKqV.TizenYouTube'],
      androidIds: ['com.google.android.youtube.tv'],
      androidLink: 'https://www.youtube.com',
      website: 'youtube.com'),
  CatalogApp('YouTube Music',
      samsungIds: ['eDYF0FXdGw.YouTubeMusic'],
      androidIds: ['com.google.android.youtube.tvmusic'],
      website: 'music.youtube.com'),
  CatalogApp('Prime Video',
      samsungIds: ['3201910019365', '3201512006785', 'org.tizen.ignition'],
      androidIds: ['com.amazon.amazonvideo.livingroom'],
      androidLink: 'https://app.primevideo.com',
      website: 'primevideo.com'),
  CatalogApp('Disney+',
      samsungIds: [
        '3201901017640',
        '3202009021709',
        '3202204027038',
        'MCmYXNxgcu.DisneyPlus',
      ],
      androidIds: ['com.disney.disneyplus'],
      androidLink: 'https://www.disneyplus.com',
      website: 'disneyplus.com'),
  CatalogApp('HBO Max',
      samsungIds: ['3202301029760', '3201601007230'],
      androidIds: ['com.wbd.stream'],
      website: 'hbomax.com'),
  CatalogApp('NOW', website: 'nowtv.it'),
  CatalogApp('Mediaset Infinity', website: 'mediasetinfinity.mediaset.it'),
  CatalogApp('RaiPlay', androidIds: ['it.rainet'], website: 'raiplay.it'),
  CatalogApp('Apple TV',
      samsungIds: ['3201807016597'],
      androidIds: ['com.apple.atve.androidtv.appletv'],
      website: 'tv.apple.com'),
  CatalogApp('Apple Music',
      samsungIds: ['3201908019041'], website: 'music.apple.com'),
  CatalogApp('Paramount+',
      samsungIds: ['3201710014981', '3202110025305'],
      androidIds: ['com.cbs.ott'],
      website: 'paramountplus.com'),
  CatalogApp('Discovery+',
      samsungIds: ['3201803015944', '3202006021105'],
      website: 'discoveryplus.com'),
  CatalogApp('DAZN',
      samsungIds: ['3201806016390'],
      androidIds: ['com.dazn'],
      website: 'dazn.com'),
  CatalogApp('Crunchyroll',
      samsungIds: ['3202302030097'],
      androidIds: ['com.crunchyroll.crunchyroid'],
      website: 'crunchyroll.com'),
  CatalogApp('Pluto TV',
      samsungIds: ['3201808016802'],
      androidIds: ['tv.pluto.android'],
      website: 'pluto.tv'),
  CatalogApp('Plex',
      samsungIds: ['3201512006963'],
      androidIds: ['com.plexapp.android'],
      androidLink: 'plex://',
      website: 'plex.tv'),
  CatalogApp('Kodi', androidIds: ['org.xbmc.kodi'], website: 'kodi.tv'),
  CatalogApp('Twitch', samsungIds: ['3202203026841'], website: 'twitch.tv'),
  CatalogApp('TikTok', samsungIds: ['3202008021577'], website: 'tiktok.com'),
  CatalogApp('Red Bull TV',
      samsungIds: ['3201602007756'], website: 'redbull.com'),
  CatalogApp('Spotify',
      samsungIds: ['3201606009684'],
      androidIds: ['com.spotify.tv.android'],
      website: 'spotify.com'),
  CatalogApp('Amazon Music',
      samsungIds: ['3201710014874'], website: 'music.amazon.com'),
  CatalogApp('Deezer', samsungIds: ['3201608010191'], website: 'deezer.com'),
  CatalogApp('Xbox', samsungIds: ['3202203026799'], website: 'xbox.com'),
  CatalogApp('GeForce NOW',
      samsungIds: ['3202102023078'], website: 'nvidia.com'),
  CatalogApp('Internet',
      samsungIds: ['org.tizen.browser', '3201907018784', '3202010022079']),
  CatalogApp('Gallery', samsungIds: ['3201710015037']),
  CatalogApp('SmartThings',
      samsungIds: ['3201710015016', '3201910019378', '3202311033054'],
      website: 'smartthings.com'),
];

String _normalize(String s) => s.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');

/// The catalog app matching a shortcut name ("HBO Max", "Netflix"…), if any.
CatalogApp? catalogAppNamed(String name) {
  final n = _normalize(name);
  if (n.isEmpty) return null;
  for (final app in appCatalog) {
    if (_normalize(app.name) == n) return app;
  }
  // Otherwise the longest catalog name contained in it
  // ("Netflix Kids" → Netflix, but "GeForce NOW" stays GeForce NOW).
  CatalogApp? best;
  for (final app in appCatalog) {
    final a = _normalize(app.name);
    if (n.contains(a) && (best == null || a.length > _normalize(best.name).length)) {
      best = app;
    }
  }
  return best;
}
