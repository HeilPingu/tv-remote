import 'package:flutter/material.dart';

import '../icon_fetcher.dart';
import '../models/app_catalog.dart';
import '../models/shortcut.dart';
import '../models/tv.dart';

/// Lets you choose which app shortcuts appear on the remote for one TV.
class ShortcutsScreen extends StatefulWidget {
  const ShortcutsScreen({
    super.key,
    required this.tv,
    required this.loadApps,
    required this.onChanged,
    this.hint,
    this.manualIdLabel = 'App ID',
  });

  final Tv tv;
  final Future<List<Shortcut>> Function() loadApps;
  final Future<void> Function() onChanged;
  final String? hint;
  final String manualIdLabel;

  @override
  State<ShortcutsScreen> createState() => _ShortcutsScreenState();
}

class _ShortcutsScreenState extends State<ShortcutsScreen> {
  List<Shortcut> _apps = [];
  bool _loading = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      final apps = await widget.loadApps();
      if (!mounted) return;
      setState(() {
        _apps = apps;
        _loading = false;
        if (apps.isEmpty) {
          _message = 'No known apps found on this TV. '
              'You can still add apps with the "Add manually" button.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = "Can't reach the TV: make sure it's on and on the same "
            'Wi-Fi, then tap the refresh button. '
            'You can still add apps manually.';
      });
    }
  }

  bool _isChosen(String appId) =>
      widget.tv.shortcuts.any((s) => s.appId == appId);

  void _toggle(Shortcut app, bool on) {
    setState(() {
      if (on) {
        if (!_isChosen(app.appId)) widget.tv.shortcuts.add(app);
      } else {
        widget.tv.shortcuts.removeWhere((s) => s.appId == app.appId);
      }
    });
    widget.onChanged();
    if (on && app.imagePath == null) _fetchIcon(app); // official icon
  }

  /// Gives a shortcut its official icon, if we know the service's website.
  /// Returns true if it worked.
  Future<bool> _fetchIcon(Shortcut app) async {
    final website = catalogAppNamed(app.name)?.website;
    if (website == null) return false;
    try {
      final result = await downloadWebsiteIcon(website);
      app
        ..imagePath = result.path
        ..imageIsIcon = true;
      await widget.onChanged();
      if (mounted) setState(() {});
      return true;
    } catch (_) {
      return false; // no internet etc.: the colored tile stays
    }
  }

  Future<void> _fetchAllIcons() async {
    final missing =
        widget.tv.shortcuts.where((s) => s.imagePath == null).toList();
    if (missing.isEmpty) {
      _snack('All shortcuts already have an image.');
      return;
    }
    _snack('Downloading official icons…');
    var done = 0;
    for (final app in missing) {
      if (await _fetchIcon(app)) done++;
    }
    _snack(done == 0
        ? 'No official icons found (check the internet connection).'
        : 'Official icons added: $done');
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _addManually() async {
    final nameCtrl = TextEditingController();
    final idCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add a shortcut'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: idCtrl,
              decoration: InputDecoration(labelText: widget.manualIdLabel),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final name = nameCtrl.text.trim();
    final id = idCtrl.text.trim();
    if (name.isEmpty || id.isEmpty) return;
    _toggle(Shortcut(name: name, appId: id), true);
  }

  @override
  Widget build(BuildContext context) {
    // Found apps + shortcuts added manually that aren't in that list.
    final extra = widget.tv.shortcuts
        .where((s) => !_apps.any((a) => a.appId == s.appId))
        .toList();
    final all = [...extra, ..._apps];

    return Scaffold(
      appBar: AppBar(
        title: Text('Shortcuts – ${widget.tv.name}'),
        actions: [
          IconButton(
            tooltip: 'Official icons for all shortcuts',
            onPressed: _fetchAllIcons,
            icon: const Icon(Icons.verified_outlined),
          ),
          IconButton(
            tooltip: 'Search the TV again',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addManually,
        icon: const Icon(Icons.add),
        label: const Text('Add manually'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(_message!),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(widget.hint ??
                      'Tick the apps you want as shortcuts on this TV:'),
                ),
                for (final app in all)
                  CheckboxListTile(
                    value: _isChosen(app.appId),
                    onChanged: (v) => _toggle(app, v ?? false),
                    title: Text(app.name),
                    subtitle: Text(app.appId),
                  ),
              ],
            ),
    );
  }
}
