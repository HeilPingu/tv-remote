import 'package:flutter/material.dart';

import '../models/tv.dart';
import '../services/discovery.dart';

/// Searches the Wi-Fi for TVs. Returns the one the user taps.
class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key, required this.savedIps});

  /// TVs already in the app (shown as "Saved").
  final Set<String> savedIps;

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  final List<FoundTv> _found = [];
  double _progress = 0;
  bool _searching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search();
  }

  Future<void> _search() async {
    setState(() {
      _found.clear();
      _progress = 0;
      _searching = true;
      _error = null;
    });
    try {
      await findTvs(
        onFound: (tv) {
          if (mounted) setState(() => _found.add(tv));
        },
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    }
    if (mounted) setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find TVs'),
        actions: [
          IconButton(
            tooltip: 'Search again',
            onPressed: _searching ? null : _search,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_searching) LinearProgressIndicator(value: _progress),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  _searching
                      ? 'Searching the Wi-Fi… (a few seconds)'
                      : 'Tap a TV to add it.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                if (_error != null)
                  Text(_error!,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error)),
                if (!_searching && _found.isEmpty && _error == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'No TVs found.\n\n'
                      '• Make sure the TV is on.\n'
                      '• The phone and the TV must be on the same Wi-Fi.\n'
                      '• You can still add a TV by typing its IP address.',
                    ),
                  ),
                for (final tv in _found)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.tv),
                      title: Text(tv.name),
                      subtitle: Text('${tv.type.label} · ${tv.ip}'),
                      trailing: widget.savedIps.contains(tv.ip)
                          ? const Text('Saved')
                          : const Icon(Icons.add),
                      onTap: widget.savedIps.contains(tv.ip)
                          ? null
                          : () => Navigator.pop(context, tv),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
