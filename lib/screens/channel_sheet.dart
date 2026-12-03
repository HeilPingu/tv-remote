import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../drivers/tv_driver.dart';
import '../models/tv.dart';

/// A number pad to go straight to a channel, plus the last channels used.
Future<void> showChannelSheet(BuildContext context, TvDriver driver, Tv tv,
    Future<void> Function() save) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ChannelSheet(driver: driver, tv: tv, save: save),
  );
}

class _ChannelSheet extends StatefulWidget {
  const _ChannelSheet(
      {required this.driver, required this.tv, required this.save});

  final TvDriver driver;
  final Tv tv;
  final Future<void> Function() save;

  @override
  State<_ChannelSheet> createState() => _ChannelSheetState();
}

class _ChannelSheetState extends State<_ChannelSheet> {
  String _number = '';
  String? _error;

  List<String> get _recent =>
      List<String>.from((widget.tv.data['recentChannels'] as List?) ?? []);

  void _type(String d) {
    if (_number.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() => _number += d);
  }

  void _delete() {
    if (_number.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _number = _number.substring(0, _number.length - 1));
  }

  Future<void> _go([String? channel]) async {
    final number = channel ?? _number;
    if (number.isEmpty) return;
    HapticFeedback.mediumImpact();
    try {
      await widget.driver.goToChannel(number);
    } on NotConnectedException {
      setState(() => _error = 'Not connected to the TV');
      return;
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      return;
    }
    // Remember it (most recent first, 6 at most).
    final recent = _recent..remove(number);
    recent.insert(0, number);
    widget.tv.data['recentChannels'] = recent.take(6).toList();
    await widget.save();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Widget key(String label, VoidCallback onTap, {IconData? icon}) {
      return Padding(
        padding: const EdgeInsets.all(6),
        child: SizedBox(
          height: 60,
          child: FilledButton.tonal(
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: onTap,
            child: icon != null
                ? Icon(icon)
                : Text(label, style: const TextStyle(fontSize: 24)),
          ),
        ),
      );
    }

    Widget row(List<Widget> keys) =>
        Row(children: [for (final k in keys) Expanded(child: k)]);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Go to channel', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Container(
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                _number.isEmpty ? '–' : _number,
                style: theme.textTheme.headlineMedium
                    ?.copyWith(letterSpacing: 6, fontWeight: FontWeight.bold),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 6),
              Text(_error!, style: TextStyle(color: colors.error)),
            ],
            if (_recent.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in _recent)
                    ActionChip(
                      avatar: const Icon(Icons.history, size: 18),
                      label: Text(c),
                      onPressed: () => _go(c),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            row([key('1', () => _type('1')), key('2', () => _type('2')), key('3', () => _type('3'))]),
            row([key('4', () => _type('4')), key('5', () => _type('5')), key('6', () => _type('6'))]),
            row([key('7', () => _type('7')), key('8', () => _type('8')), key('9', () => _type('9'))]),
            row([
              key('', _delete, icon: Icons.backspace_outlined),
              key('0', () => _type('0')),
              Padding(
                padding: const EdgeInsets.all(6),
                child: SizedBox(
                  height: 60,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: _number.isEmpty ? null : () => _go(),
                    child: const Text('Go', style: TextStyle(fontSize: 20)),
                  ),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
