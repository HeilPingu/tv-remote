import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models/tv.dart';

/// Saves and loads the list of TVs on the phone.
class TvStore {
  TvStore._(this._prefs);

  final SharedPreferences _prefs;

  static Future<TvStore> open() async =>
      TvStore._(await SharedPreferences.getInstance());

  List<Tv> loadTvs() {
    final raw = _prefs.getString('tvs');
    if (raw != null) {
      return (jsonDecode(raw) as List)
          .map((e) => Tv.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }

    // Bring over the TV saved by the very first version of the app.
    final oldIp = _prefs.getString('ip');
    if (oldIp != null && oldIp.isNotEmpty) {
      final token = _prefs.getString('token_$oldIp');
      return [
        Tv(
          name: 'Home TV',
          ip: oldIp,
          mac: _prefs.getString('mac_$oldIp'),
          data: {if (token != null) 'token': token},
        ),
      ];
    }
    return [];
  }

  int loadCurrentIndex() => _prefs.getInt('current') ?? 0;

  /// The app version that was running last time (for "What's new").
  String? get lastSeenVersion => _prefs.getString('last_seen_version');

  Future<void> setLastSeenVersion(String version) =>
      _prefs.setString('last_seen_version', version);

  Future<void> save(List<Tv> tvs, int currentIndex) async {
    await _prefs.setString(
        'tvs', jsonEncode(tvs.map((t) => t.toJson()).toList()));
    await _prefs.setInt('current', currentIndex);
  }
}
