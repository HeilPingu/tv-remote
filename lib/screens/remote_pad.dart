import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_style.dart';
import '../models/remote_key.dart';
import '../models/remote_layout.dart';
import '../models/shortcut.dart';

/// A round button that reacts when touched: it sinks, lights up and
/// bounces back, with a small vibration.
class PressableCircle extends StatefulWidget {
  const PressableCircle({
    super.key,
    required this.size,
    required this.color,
    required this.child,
    this.onTap,
    this.strongHaptic = false,
    this.haptic = true,
  });

  final double size;
  final Color color;
  final Widget child;
  final VoidCallback? onTap;
  final bool strongHaptic;
  final bool haptic;

  @override
  State<PressableCircle> createState() => _PressableCircleState();
}

class _PressableCircleState extends State<PressableCircle> {
  bool _down = false;

  void _setDown(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final glow = Theme.of(context).colorScheme.primary;
    return Listener(
      onPointerDown: (_) => _setDown(true),
      onPointerUp: (_) => _setDown(false),
      onPointerCancel: (_) => _setDown(false),
      child: AnimatedScale(
        scale: _down ? 0.86 : 1.0,
        duration: Duration(milliseconds: _down ? 70 : 380),
        curve: _down ? Curves.easeOut : Curves.elasticOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _down ? Color.lerp(widget.color, glow, 0.35) : widget.color,
            boxShadow: [
              if (_down)
                BoxShadow(
                  color: glow.withValues(alpha: 0.45),
                  blurRadius: 14,
                  spreadRadius: 1,
                )
              else
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.onTap == null
                  ? null
                  : () {
                      if (widget.haptic) {
                        widget.strongHaptic
                            ? HapticFeedback.mediumImpact()
                            : HapticFeedback.lightImpact();
                      }
                      widget.onTap!();
                    },
              child: ClipOval(child: Center(child: widget.child)),
            ),
          ),
        ),
      ),
    );
  }
}

/// One round remote button (power, volume, arrows…).
class RemoteButtonView extends StatelessWidget {
  const RemoteButtonView({
    super.key,
    required this.remoteKey,
    required this.size,
    this.onPressed,
  });

  final RemoteKey remoteKey;
  final double size;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final info = remoteKey.info;

    // Power stands out in red, OK in the main color, the rest are calm.
    final (Color bg, Color fg) = switch (remoteKey) {
      RemoteKey.power => (colors.errorContainer, colors.onErrorContainer),
      RemoteKey.ok => (colors.primaryContainer, colors.onPrimaryContainer),
      _ => (colors.secondaryContainer, colors.onSecondaryContainer),
    };

    return PressableCircle(
      size: size,
      color: bg,
      strongHaptic: remoteKey == RemoteKey.power || remoteKey == RemoteKey.ok,
      onTap: onPressed,
      child: info.icon != null
          ? Icon(info.icon, size: size * 0.45, color: fg)
          : Text(
              info.text ?? '?',
              style: TextStyle(
                fontSize: size * 0.26,
                fontWeight: FontWeight.bold,
                color: fg,
              ),
            ),
    );
  }
}

/// A round app button (Netflix…) placed inside the remote.
class AppButtonView extends StatelessWidget {
  const AppButtonView({
    super.key,
    required this.name,
    required this.size,
    this.shortcut,
    this.onPressed,
  });

  final String name;
  final double size;

  /// This TV's shortcut with the same name (null = not on this TV).
  final Shortcut? shortcut;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final style = styleForApp(name);
    final path = shortcut?.imagePath;
    final hasImage = path != null && File(path).existsSync();
    final isIcon = shortcut?.imageIsIcon ?? false;

    final Widget content;
    if (hasImage && isIcon) {
      content = Padding(
        padding: EdgeInsets.all(size * 0.16),
        child: Image.file(File(path), fit: BoxFit.contain),
      );
    } else if (hasImage) {
      content = SizedBox.expand(child: Image.file(File(path), fit: BoxFit.cover));
    } else {
      content = Icon(style.icon, size: size * 0.45, color: style.foreground);
    }

    return Opacity(
      opacity: shortcut == null ? 0.35 : 1, // faded: not on this TV
      child: Tooltip(
        message: name,
        child: PressableCircle(
          size: size,
          color: hasImage && isIcon ? Colors.white : style.background,
          haptic: false, // opening the app already vibrates
          onTap: onPressed,
          child: content,
        ),
      ),
    );
  }
}

/// Finds this TV's shortcut for an app button (names compared loosely).
Shortcut? shortcutNamed(List<Shortcut> apps, String name) {
  final n = name.toLowerCase().trim();
  for (final s in apps) {
    if (s.name.toLowerCase().trim() == n) return s;
  }
  return null;
}

/// Draws any pad item: a remote button or an app button.
class PadItemView extends StatelessWidget {
  const PadItemView({
    super.key,
    required this.item,
    required this.size,
    this.apps = const [],
    this.onPressed,
  });

  final PadItem item;
  final double size;
  final List<Shortcut> apps;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final app = item.app;
    if (app != null) {
      return AppButtonView(
        name: app,
        size: size,
        shortcut: shortcutNamed(apps, app),
        onPressed: onPressed,
      );
    }
    return RemoteButtonView(
        remoteKey: item.key!, size: size, onPressed: onPressed);
  }
}

/// Keys that keep repeating while you hold them.
const repeatableKeys = {
  RemoteKey.up,
  RemoteKey.down,
  RemoteKey.left,
  RemoteKey.right,
  RemoteKey.volumeUp,
  RemoteKey.volumeDown,
  RemoteKey.channelUp,
  RemoteKey.channelDown,
  RemoteKey.rewind,
  RemoteKey.fastForward,
};

/// Hold the child to repeat [onRepeat] quickly, like a real remote.
class RepeatOnHold extends StatefulWidget {
  const RepeatOnHold({super.key, required this.onRepeat, required this.child});

  final VoidCallback onRepeat;
  final Widget child;

  @override
  State<RepeatOnHold> createState() => _RepeatOnHoldState();
}

class _RepeatOnHoldState extends State<RepeatOnHold> {
  Timer? _timer;

  void _start() {
    HapticFeedback.mediumImpact();
    widget.onRepeat();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 130), (_) {
      HapticFeedback.selectionClick(); // a small tick for every repeat
      widget.onRepeat();
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: (_) => _start(),
      onLongPressEnd: (_) => _stop(),
      onLongPressCancel: _stop,
      child: widget.child,
    );
  }
}

/// All the remote's buttons, arranged as the user chose (grid or free).
class RemotePad extends StatelessWidget {
  const RemotePad({
    super.key,
    required this.layout,
    required this.onPress,
    this.onApp,
    this.apps = const [],
    this.showApps = false,
  });

  final RemoteLayout layout;
  final void Function(RemoteKey key) onPress;

  /// Called with the app name when an app button is pressed.
  final void Function(String app)? onApp;

  /// This TV's shortcuts (for app buttons' pictures).
  final List<Shortcut> apps;

  /// Show app buttons placed in the layout.
  final bool showApps;

  Widget? _build(PadItem? item, double size) {
    if (item == null) return null;
    final app = item.app;
    if (app != null) {
      if (!showApps) return null;
      return AppButtonView(
        name: app,
        size: size,
        shortcut: shortcutNamed(apps, app),
        onPressed: () => onApp?.call(app),
      );
    }
    final key = item.key!;
    final button =
        RemoteButtonView(remoteKey: key, size: size, onPressed: () => onPress(key));
    if (!repeatableKeys.contains(key)) return button;
    return RepeatOnHold(onRepeat: () => onPress(key), child: button);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;

      if (layout.mode == LayoutMode.grid) {
        final cell = gridCellSize(width, layout);
        return GridView.count(
          crossAxisCount: layout.columns,
          childAspectRatio: cell.aspect,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final item in layout.grid)
              Center(child: _build(item, cell.button) ?? const SizedBox.shrink()),
          ],
        );
      }

      final height = width * freeCanvasAspect * layout.scale;
      final base = freeBaseSize(width, layout);
      return SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: [
            for (final b in layout.free)
              if (_build(b.item, base * b.size) case final child?)
                freePositioned(b, width, height, base, child),
          ],
        ),
      );
    });
  }
}

/// Grid cells are a bit wider than tall, so the remote isn't too long.
const double gridCellAspect = 1.3;

/// Cell shape and button size in grid mode, including the user's scale.
({double aspect, double button}) gridCellSize(double width, RemoteLayout l) {
  final cellWidth = width / l.columns;
  final aspect = gridCellAspect / l.scale; // smaller scale → shorter rows
  final cellHeight = cellWidth / aspect;
  final button =
      max(min(min(cellWidth, cellHeight) - 10, 76.0 * l.scale), 24.0);
  return (aspect: aspect, button: button);
}

/// Normal button size in free mode, including the user's scale.
double freeBaseSize(double width, RemoteLayout l) => width / 5.5 * l.scale;

/// Places a free-mode button on the canvas (x, y are its centre).
Widget freePositioned(
    FreeButton b, double width, double height, double base, Widget child) {
  final size = base * b.size;
  return Positioned(
    left: b.x * width - size / 2,
    top: b.y * height - size / 2,
    width: size,
    height: size,
    child: child,
  );
}
