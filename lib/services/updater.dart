import 'dart:convert';
import 'dart:io';

import 'package:url_launcher/url_launcher.dart';

import '../changelog.dart';
import 'app_log.dart';

/// Where new versions are published.
const githubRepo = 'HeilPingu/tv-remote';

/// A newer version found on GitHub.
class AvailableUpdate {
  AvailableUpdate(this.version, this.notes, this.apkUrl, this.pageUrl);

  final String version;
  final String notes;
  final String? apkUrl; // the .apk file
  final String pageUrl; // the Release page, as a fallback
}

/// "2.10.0" > "2.9.3"? Compares number by number.
bool isNewer(String candidate, String current) {
  List<int> parts(String v) => v
      .replaceFirst(RegExp('^v'), '')
      .split('.')
      .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
      .toList();
  final a = parts(candidate);
  final b = parts(current);
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0;
    final y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// Asks GitHub for the latest Release. Returns it if it's newer than this
/// app, null if the app is up to date. Throws if GitHub can't be reached.
Future<AvailableUpdate?> checkForUpdate() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final request = await client.getUrl(
        Uri.parse('https://api.github.com/repos/$githubRepo/releases/latest'));
    request.headers.set('Accept', 'application/vnd.github+json');
    request.headers.set('User-Agent', 'tv-remote-app');
    final response = await request.close().timeout(const Duration(seconds: 10));
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode == 404) return null; // no releases yet
    if (response.statusCode != 200) {
      throw Exception('GitHub answered ${response.statusCode}');
    }

    final data = jsonDecode(body) as Map<String, dynamic>;
    final tag = (data['tag_name'] ?? '').toString();
    final version = tag.replaceFirst(RegExp('^v'), '');
    AppLog.add('Update', 'latest on GitHub: $version, this app: $appVersion');
    if (!isNewer(version, appVersion)) return null;

    String? apkUrl;
    for (final asset in (data['assets'] as List? ?? [])) {
      final a = Map<String, dynamic>.from(asset as Map);
      if ((a['name'] ?? '').toString().endsWith('.apk')) {
        apkUrl = a['browser_download_url']?.toString();
      }
    }
    return AvailableUpdate(
      version,
      (data['body'] ?? '').toString(),
      apkUrl,
      (data['html_url'] ?? 'https://github.com/$githubRepo/releases')
          .toString(),
    );
  } finally {
    client.close();
  }
}

/// Downloads the new version: the phone's browser downloads the .apk,
/// then tapping the finished download installs it.
Future<void> downloadUpdate(AvailableUpdate update) async {
  final url = Uri.parse(update.apkUrl ?? update.pageUrl);
  AppLog.add('Update', 'downloading ${update.version} from $url');
  await launchUrl(url, mode: LaunchMode.externalApplication);
}
