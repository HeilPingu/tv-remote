import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Folder inside the app where shortcut pictures are kept.
Future<String> shortcutImagesFolder() async {
  final docs = await getApplicationDocumentsDirectory();
  final folder = Directory('${docs.path}/shortcut_images');
  await folder.create(recursive: true);
  return folder.path;
}

/// "https://www.Netflix.com/it/" → "www.netflix.com"
String cleanDomain(String input) {
  var d = input.trim().toLowerCase();
  d = d.replaceFirst(RegExp(r'^[a-z]+://'), '');
  return d.split('/').first;
}

/// Downloads the official icon of a website (the one browsers show on
/// the tab) and saves it in the app. Returns where it was saved, and
/// whether the icon is small (it may look blurry).
Future<({String path, bool small})> downloadWebsiteIcon(String website) async {
  final domain = cleanDomain(website);
  if (domain.isEmpty || !domain.contains('.')) {
    throw Exception('"$website" is not a website address');
  }

  // Google's public icon service: gives the biggest icon the site has.
  final uri = Uri.https(
      'www.google.com', '/s2/favicons', {'domain': domain, 'sz': '256'});

  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final request = await client.getUrl(uri);
    final response = await request.close();
    final bytes = await consolidateHttpClientResponseBytes(response);
    if (response.statusCode != 200 || bytes.isEmpty) {
      throw Exception('No icon found for $domain');
    }

    // Make sure it's a real picture, and check its size.
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final width = frame.image.width;
    frame.image.dispose();

    final path = '${await shortcutImagesFolder()}/'
        'icon_${DateTime.now().microsecondsSinceEpoch}.png';
    await File(path).writeAsBytes(bytes);
    return (path: path, small: width < 64);
  } on SocketException {
    throw Exception('No internet connection');
  } finally {
    client.close();
  }
}
