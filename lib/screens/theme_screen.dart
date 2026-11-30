import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../models/theme_options.dart';

class ThemeScreen extends StatelessWidget {
  const ThemeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Theme')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final option in themeOptions)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: _Swatch(option: option),
                  title: Text(option.name),
                  subtitle: Text(option.description),
                  trailing: appSettings.themeId == option.id
                      ? Icon(Icons.check_circle,
                          color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () => appSettings.setTheme(option.id),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A small preview of a theme's colors.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.option});

  final ThemeOption option;

  @override
  Widget build(BuildContext context) {
    if (option.isPhone) {
      return const CircleAvatar(child: Icon(Icons.wallpaper));
    }
    final s = option.scheme;
    Widget dot(Color c) => Container(
          width: 16,
          height: 16,
          margin: const EdgeInsets.only(right: 3),
          decoration: BoxDecoration(
            color: c,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24),
          ),
        );
    return SizedBox(
      width: 60,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [dot(s.primary), dot(s.secondaryContainer), dot(s.surface)],
      ),
    );
  }
}
