import 'dart:ui';

import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../help/guides.dart';

/// The language to show guides in: the one picked, else the phone's.
String guideLanguage() {
  final picked = appSettings.guideLanguage;
  if (picked != null && guideLanguages.containsKey(picked)) return picked;
  final phone = PlatformDispatcher.instance.locale.languageCode;
  return guideLanguages.containsKey(phone) ? phone : 'en';
}

/// Settings → Help: the list of guides, with a language switch.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appSettings,
      builder: (context, _) {
        final lang = guideLanguage();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Help'),
            actions: [_LanguageMenu(lang: lang)],
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              for (final topic in guideTopics)
                ListTile(
                  leading: Icon(topic.icon),
                  title: Text(topic.title(lang)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openGuide(context, topic.id),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Opens one guide (e.g. "samsung" for a Samsung TV's setup).
void openGuide(BuildContext context, String id) {
  final matches = guideTopics.where((t) => t.id == id);
  if (matches.isEmpty) return;
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => GuideScreen(topic: matches.first)),
  );
}

class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu({required this.lang});

  final String lang;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Language',
      initialValue: lang,
      onSelected: appSettings.setGuideLanguage,
      itemBuilder: (_) => [
        for (final e in guideLanguages.entries)
          PopupMenuItem(value: e.key, child: Text(e.value)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            const Icon(Icons.translate, size: 20),
            const SizedBox(width: 6),
            Text(lang.toUpperCase()),
          ],
        ),
      ),
    );
  }
}

/// One guide, drawn from its simple text format.
class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key, required this.topic});

  final GuideTopic topic;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appSettings,
      builder: (context, _) {
        final lang = guideLanguage();
        final theme = Theme.of(context);
        final widgets = <Widget>[];

        for (final raw in topic.body(lang).trim().split('\n')) {
          final line = raw.trimRight();
          if (line.isEmpty) {
            widgets.add(const SizedBox(height: 6));
          } else if (line.startsWith('## ')) {
            widgets.add(Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 6),
              child: Text(line.substring(3),
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
            ));
          } else if (line.startsWith('- ')) {
            widgets.add(_Item(marker: '•', text: line.substring(2)));
          } else if (RegExp(r'^\d+\. ').hasMatch(line)) {
            final dot = line.indexOf('. ');
            widgets.add(_Item(
                marker: '${line.substring(0, dot)}.',
                text: line.substring(dot + 2)));
          } else {
            widgets.add(Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(line, style: theme.textTheme.bodyLarge),
            ));
          }
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(topic.title(lang)),
            actions: [_LanguageMenu(lang: lang)],
          ),
          body: SelectionArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: widgets,
            ),
          ),
        );
      },
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.marker, required this.text});

  final String marker;
  final String text;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 24, child: Text(marker, style: style)),
          Expanded(child: Text(text, style: style)),
        ],
      ),
    );
  }
}
