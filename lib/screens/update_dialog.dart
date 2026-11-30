import 'package:flutter/material.dart';

import '../changelog.dart';
import '../services/updater.dart';

/// "Version X is available" with what's new, and an Update button.
Future<void> showUpdateDialog(BuildContext context, AvailableUpdate update) {
  // The release notes are Markdown bullets: show them as plain lines.
  final notes = update.notes
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.startsWith('- '))
      .map((l) => '•  ${l.substring(2)}')
      .join('\n');

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Version ${update.version} is available'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('You have version $appVersion.',
                style: Theme.of(ctx).textTheme.bodySmall),
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(notes),
            ],
            const SizedBox(height: 16),
            Text(
              'Tap Update: the download starts in your browser. When it '
              'finishes, open the file to install it. Your TVs and settings '
              'stay as they are.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Later'),
        ),
        FilledButton.icon(
          onPressed: () {
            Navigator.pop(ctx);
            downloadUpdate(update);
          },
          icon: const Icon(Icons.download),
          label: const Text('Update'),
        ),
      ],
    ),
  );
}
