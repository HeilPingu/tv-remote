import 'dart:io';

import 'package:flutter/material.dart';

import '../models/app_style.dart';
import '../models/shortcut.dart';

/// A shortcut on the remote: an official icon, the user's own image,
/// or a colored tile with the name.
class ShortcutTile extends StatelessWidget {
  const ShortcutTile({
    super.key,
    required this.app,
    required this.onTap,
    required this.onLongPress,
  });

  final Shortcut app;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final style = styleForApp(app.name);
    final path = app.imagePath;
    final hasImage = path != null && File(path).existsSync();

    final Widget content;
    if (!hasImage) {
      content = _colorTile(style);
    } else if (app.imageIsIcon) {
      // Official icon: whole logo, centred, no name needed.
      content = Padding(
        padding: const EdgeInsets.all(14),
        child: Image.file(
          File(path),
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
      );
    } else {
      // Photo from the gallery: fills the tile, no name.
      content = Image.file(File(path), fit: BoxFit.cover);
    }

    return Tooltip(
      message: app.name, // the name still appears on long-press/hover
      child: Material(
        color: hasImage && app.imageIsIcon
            ? Colors.white
            : style.background,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: SizedBox.expand(child: content),
        ),
      ),
    );
  }

  Widget _colorTile(AppStyle style) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(style.icon, color: style.foreground, size: 32),
          const SizedBox(height: 6),
          Text(
            app.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: style.foreground,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
