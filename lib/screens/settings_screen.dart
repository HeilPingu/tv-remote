import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../changelog.dart';
import '../models/shortcut.dart';
import 'changelog_screen.dart';
import 'layout_editor_screen.dart';
import 'help_screen.dart';
import 'log_screen.dart';
import 'update_dialog.dart';
import '../services/updater.dart';
import 'theme_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.apps = const []});

  /// The current TV's shortcuts (for app buttons in the remote).
  final List<Shortcut> apps;

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('Help & setup guides'),
            subtitle: const Text('Italiano · English · Français · Español'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const HelpScreen()),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Theme'),
            subtitle: const Text("Ready-made themes or your phone's colors"),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const ThemeScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard_customize_outlined),
            title: const Text('Customize buttons'),
            subtitle: const Text('Move, add or remove the remote buttons'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, LayoutEditorScreen(apps: apps)),
          ),
          ListenableBuilder(
            listenable: appSettings,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ListTile(
                  leading: Icon(Icons.apps_outlined),
                  title: Text('Where shortcuts appear'),
                ),
                RadioListTile<bool>(
                  value: false,
                  groupValue: appSettings.shortcutsInRemote,
                  onChanged: (v) => appSettings.setShortcutsInRemote(false),
                  title: const Text('Separate section below the remote'),
                  subtitle: const Text('Tiles with the app icons (as now)'),
                ),
                RadioListTile<bool>(
                  value: true,
                  groupValue: appSettings.shortcutsInRemote,
                  onChanged: (v) => appSettings.setShortcutsInRemote(true),
                  title: const Text('As buttons inside the remote'),
                  subtitle: const Text(
                      'Place them yourself in Customize buttons → + → Apps'),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.keyboard_outlined),
                  title: const Text('Show keyboard and microphone buttons'),
                  value: appSettings.showTyping,
                  onChanged: appSettings.setShowTyping,
                ),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: appSettings,
            builder: (context, _) => SwitchListTile(
              secondary: const Icon(Icons.volume_up_outlined),
              title: const Text("Phone's volume buttons control the TV"),
              subtitle: const Text('While the app is open and connected'),
              value: appSettings.volumeKeys,
              onChanged: appSettings.setVolumeKeys,
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.new_releases_outlined),
            title: const Text("What's new"),
            subtitle: const Text('Every update and what it changed'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const ChangelogScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('Connection log'),
            subtitle: const Text('What the app and the TV said, to fix problems'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const LogScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.system_update_outlined),
            title: const Text('Check for updates'),
            subtitle: const Text('New versions are published on GitHub'),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              messenger.showSnackBar(
                  const SnackBar(content: Text('Checking for updates…')));
              try {
                final update = await checkForUpdate();
                if (!context.mounted) return;
                messenger.hideCurrentSnackBar();
                if (update == null) {
                  messenger.showSnackBar(SnackBar(
                      content: Text('You have the latest version ($appVersion)')));
                } else {
                  await showUpdateDialog(context, update);
                }
              } catch (e) {
                messenger.hideCurrentSnackBar();
                messenger.showSnackBar(const SnackBar(
                    content: Text("Couldn't reach GitHub. Check the internet.")));
              }
            },
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('About'),
            subtitle: Text('TV Remote $appVersion\nFree and ad-free'),
            isThreeLine: true,
          ),
        ],
      ),
    );
  }
}
