import 'package:flutter/material.dart';

import '../changelog.dart';

/// The full list of updates.
class ChangelogScreen extends StatelessWidget {
  const ChangelogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("What's new")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final entry in changelog)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _EntryContent(entry: entry),
              ),
            ),
        ],
      ),
    );
  }
}

class _EntryContent extends StatelessWidget {
  const _EntryContent({required this.entry});

  final ChangelogEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text('Version ${entry.version}',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const Spacer(),
            Text(entry.date, style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        for (final change in entry.changes)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('•  '),
                Expanded(child: Text(change)),
              ],
            ),
          ),
      ],
    );
  }
}

/// The window shown once after an update.
Future<void> showWhatsNew(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text("What's new"),
      content: SingleChildScrollView(
        child: _EntryContent(entry: changelog.first),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(ctx);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChangelogScreen()),
            );
          },
          child: const Text('All updates'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
