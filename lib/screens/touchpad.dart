import 'package:flutter/material.dart';

import '../models/remote_key.dart';
import 'remote_pad.dart';

/// Swipe to move, tap for OK. Plus a row of the most used buttons.
class Touchpad extends StatefulWidget {
  const Touchpad({super.key, required this.onKey});

  final void Function(RemoteKey key) onKey;

  @override
  State<Touchpad> createState() => _TouchpadState();
}

class _TouchpadState extends State<Touchpad> {
  /// How far the finger moves for one step on the TV.
  static const _step = 45.0;

  Offset _moved = Offset.zero;

  void _onPan(DragUpdateDetails d) {
    _moved += d.delta;
    while (_moved.dx.abs() >= _step || _moved.dy.abs() >= _step) {
      if (_moved.dx.abs() > _moved.dy.abs()) {
        final goRight = _moved.dx > 0;
        widget.onKey(goRight ? RemoteKey.right : RemoteKey.left);
        _moved = Offset(_moved.dx - (goRight ? _step : -_step), 0);
      } else {
        final goDown = _moved.dy > 0;
        widget.onKey(goDown ? RemoteKey.down : RemoteKey.up);
        _moved = Offset(0, _moved.dy - (goDown ? _step : -_step));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final screenHeight = MediaQuery.of(context).size.height;

    Widget button(RemoteKey key, {bool repeat = false}) {
      final b = RemoteButtonView(
        remoteKey: key,
        size: 52,
        onPressed: () => widget.onKey(key),
      );
      return repeat ? RepeatOnHold(onRepeat: () => widget.onKey(key), child: b) : b;
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            button(RemoteKey.power),
            button(RemoteKey.home),
            button(RemoteKey.back),
          ],
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => widget.onKey(RemoteKey.ok),
          onPanStart: (_) => _moved = Offset.zero,
          onPanUpdate: _onPan,
          child: Container(
            height: screenHeight * 0.38,
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.touch_app_outlined,
                      size: 40, color: colors.onSurfaceVariant),
                  const SizedBox(height: 8),
                  Text(
                    'Swipe to move · Tap for OK',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            button(RemoteKey.volumeDown, repeat: true),
            button(RemoteKey.mute),
            button(RemoteKey.volumeUp, repeat: true),
          ],
        ),
      ],
    );
  }
}
