import 'dart:math';

import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../models/remote_key.dart';
import '../models/remote_layout.dart';
import '../models/shortcut.dart';
import 'remote_pad.dart';

/// Move, add and remove the remote's buttons, in grid or free mode.
class LayoutEditorScreen extends StatefulWidget {
  const LayoutEditorScreen({super.key, this.apps = const []});

  /// The current TV's shortcuts, offered as app buttons.
  final List<Shortcut> apps;

  @override
  State<LayoutEditorScreen> createState() => _LayoutEditorScreenState();
}

class _LayoutEditorScreenState extends State<LayoutEditorScreen> {
  int? _selected; // free mode: index of the selected button

  RemoteLayout get _layout => appSettings.layout;

  void _changed() {
    setState(() {});
    appSettings.saveLayout();
  }

  // ── Shared ──

  Future<PadItem?> _pickItem() {
    final showApps = appSettings.shortcutsInRemote;
    Widget choice(BuildContext ctx, PadItem item) => Column(
          children: [
            PadItemView(
              item: item,
              size: 48,
              apps: widget.apps,
              onPressed: () => Navigator.pop(ctx, item),
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        );

    return showModalBottomSheet<PadItem>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.8),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [
              Text('Add a button', style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 5,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.75,
                children: [
                  for (final key in RemoteKey.values)
                    choice(ctx, PadItem.key(key)),
                ],
              ),
              if (showApps) ...[
                const Divider(height: 32),
                Text('Apps', style: Theme.of(ctx).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  "This TV's shortcuts. On a TV without that app the button "
                  'is faded.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (widget.apps.isEmpty)
                  const Text('No shortcuts yet: add some with "Edit" '
                      'under Shortcuts on the remote screen.')
                else
                  GridView.count(
                    crossAxisCount: 5,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 0.75,
                    children: [
                      for (final app in widget.apps)
                        choice(ctx, PadItem.app(app.name)),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _reset() async {
    final isGrid = _layout.mode == LayoutMode.grid;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset the layout?'),
        content: Text(isGrid
            ? 'The grid goes back to the original buttons and positions.'
            : 'The free layout goes back to the original buttons and positions.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (isGrid) {
      _layout.resetGrid();
    } else {
      _layout.resetFree();
    }
    _selected = null;
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    final isGrid = _layout.mode == LayoutMode.grid;

    final modeSwitch = SegmentedButton<LayoutMode>(
      segments: const [
        ButtonSegment(
          value: LayoutMode.grid,
          label: Text('Grid'),
          icon: Icon(Icons.grid_view),
        ),
        ButtonSegment(
          value: LayoutMode.free,
          label: Text('Free'),
          icon: Icon(Icons.open_with),
        ),
      ],
      selected: {_layout.mode},
      onSelectionChanged: (s) {
        _layout.mode = s.first;
        _selected = null;
        _changed();
      },
    );

    final sizeSlider = Row(
      children: [
        const Text('Button size'),
        Expanded(
          child: Slider(
            value: _layout.scale,
            min: RemoteLayout.minScale,
            max: RemoteLayout.maxScale,
            divisions: 16,
            label: '${(_layout.scale * 100).round()}%',
            onChanged: (v) => setState(() => _layout.scale = v),
            onChangeEnd: (_) => appSettings.saveLayout(),
          ),
        ),
        SizedBox(
          width: 44,
          child: Text('${(_layout.scale * 100).round()}%',
              textAlign: TextAlign.end),
        ),
      ],
    );

    final help = Text(
      isGrid
          ? 'Hold and drag a button onto another cell to move it. '
              'Tap − to remove a button, tap an empty cell to add one.'
          : 'Drag buttons anywhere. Tap a button to select it, then change '
              'its size or delete it. Use + to add buttons.',
      style: Theme.of(context).textTheme.bodySmall,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customize buttons'),
        actions: [
          TextButton.icon(
            onPressed: _reset,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Reset'),
          ),
        ],
      ),
      floatingActionButton: isGrid
          ? null
          : FloatingActionButton(
              tooltip: 'Add a button',
              onPressed: () async {
                final item = await _pickItem();
                if (item == null) return;
                _layout.free.add(FreeButton(item, 0.5, 0.5));
                _selected = _layout.free.length - 1;
                _changed();
              },
              child: const Icon(Icons.add),
            ),
      body: SafeArea(
        child: isGrid
            ? ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  modeSwitch,
                  const SizedBox(height: 8),
                  sizeSlider,
                  help,
                  const SizedBox(height: 16),
                  ..._gridEditor(),
                ],
              )
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    modeSwitch,
                    const SizedBox(height: 8),
                    sizeSlider,
                    help,
                    const SizedBox(height: 12),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, c) => _freeCanvas(c),
                      ),
                    ),
                    _selectedControls(),
                  ],
                ),
              ),
      ),
    );
  }

  // ── Grid mode ──

  List<Widget> _gridEditor() {
    return [
      Row(
        children: [
          const Text('Columns'),
          const Spacer(),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 3, label: Text('3')),
              ButtonSegment(value: 4, label: Text('4')),
              ButtonSegment(value: 5, label: Text('5')),
            ],
            selected: {_layout.columns},
            onSelectionChanged: (s) {
              _layout.columns = s.first;
              _changed();
            },
          ),
        ],
      ),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, c) {
        final cell = gridCellSize(c.maxWidth, _layout);
        final size = max(cell.button - 4, 24.0);
        return GridView.count(
          crossAxisCount: _layout.columns,
          childAspectRatio: cell.aspect,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < _layout.grid.length; i++) _gridCell(i, size),
          ],
        );
      }),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: () {
              _layout.grid
                  .addAll(List<PadItem?>.filled(_layout.columns, null));
              _changed();
            },
            icon: const Icon(Icons.add),
            label: const Text('Add a row'),
          ),
          OutlinedButton.icon(
            onPressed: _lastRowEmpty ? _removeLastRow : null,
            icon: const Icon(Icons.remove),
            label: const Text('Remove empty last row'),
          ),
        ],
      ),
    ];
  }

  int get _lastRowLength {
    final rest = _layout.grid.length % _layout.columns;
    return rest == 0 ? _layout.columns : rest;
  }

  bool get _lastRowEmpty =>
      _layout.grid.isNotEmpty &&
      _layout.grid
          .sublist(_layout.grid.length - _lastRowLength)
          .every((k) => k == null);

  void _removeLastRow() {
    final len = _layout.grid.length;
    _layout.grid.removeRange(len - _lastRowLength, len);
    _changed();
  }

  Widget _gridCell(int i, double size) {
    final key = _layout.grid[i];
    final colors = Theme.of(context).colorScheme;

    return DragTarget<int>(
      onWillAcceptWithDetails: (d) => d.data != i,
      onAcceptWithDetails: (d) {
        final from = d.data;
        final moved = _layout.grid[from];
        _layout.grid[from] = _layout.grid[i];
        _layout.grid[i] = moved;
        _changed();
      },
      builder: (context, candidates, rejected) {
        final Widget content;
        if (key == null) {
          content = InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final picked = await _pickItem();
              if (picked == null) return;
              _layout.grid[i] = picked;
              _changed();
            },
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Icon(Icons.add, color: colors.outline),
            ),
          );
        } else {
          final visual = IgnorePointer(
              child: PadItemView(item: key, size: size, apps: widget.apps));
          content = LongPressDraggable<int>(
            data: i,
            feedback: Material(
              color: Colors.transparent,
              child: PadItemView(item: key, size: size, apps: widget.apps),
            ),
            childWhenDragging: Opacity(opacity: 0.3, child: visual),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                visual,
                Positioned(
                  top: -6,
                  right: -6,
                  child: GestureDetector(
                    onTap: () {
                      _layout.grid[i] = null;
                      _changed();
                    },
                    child: const CircleAvatar(
                      radius: 11,
                      backgroundColor: Colors.red,
                      child: Icon(Icons.remove, size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          alignment: Alignment.center,
          decoration: candidates.isNotEmpty
              ? BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                )
              : null,
          child: content,
        );
      },
    );
  }

  // ── Free mode ──

  Widget _freeCanvas(BoxConstraints c) {
    final canvasAspect = freeCanvasAspect * _layout.scale;
    final width = min(c.maxWidth, c.maxHeight / canvasAspect);
    final height = width * canvasAspect;
    final base = freeBaseSize(width, _layout);
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: GestureDetector(
        // Tap on empty space: deselect.
        onTap: () => setState(() => _selected = null),
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            border: Border.all(color: colors.outlineVariant),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Stack(
            children: [
              for (var i = 0; i < _layout.free.length; i++)
                _freeItem(i, width, height, base, colors),
            ],
          ),
        ),
      ),
    );
  }

  Widget _freeItem(
      int i, double width, double height, double base, ColorScheme colors) {
    final b = _layout.free[i];
    final selected = _selected == i;

    return freePositioned(
      b,
      width,
      height,
      base,
      GestureDetector(
        onTap: () => setState(() => _selected = i),
        onPanStart: (_) => setState(() => _selected = i),
        onPanUpdate: (d) => setState(() {
          // Keep the whole button inside the canvas.
          final halfX = (base * b.size / 2) / width;
          final halfY = (base * b.size / 2) / height;
          b.x = (b.x + d.delta.dx / width).clamp(halfX, 1 - halfX).toDouble();
          b.y = (b.y + d.delta.dy / height).clamp(halfY, 1 - halfY).toDouble();
        }),
        onPanEnd: (_) => appSettings.saveLayout(),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: selected
                ? Border.all(color: colors.primary, width: 3)
                : null,
          ),
          child: IgnorePointer(
            child: PadItemView(
                item: b.item, size: base * b.size, apps: widget.apps),
          ),
        ),
      ),
    );
  }

  Widget _selectedControls() {
    final i = _selected;
    if (i == null || i >= _layout.free.length) {
      return const SizedBox(height: 56);
    }
    final b = _layout.free[i];
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(b.item.label, overflow: TextOverflow.ellipsis),
          ),
          const Icon(Icons.photo_size_select_small, size: 18),
          Expanded(
            child: Slider(
              value: b.size,
              min: 0.6,
              max: 1.8,
              onChanged: (v) => setState(() => b.size = v),
              onChangeEnd: (_) => appSettings.saveLayout(),
            ),
          ),
          IconButton(
            tooltip: 'Delete this button',
            onPressed: () {
              _layout.free.removeAt(i);
              _selected = null;
              _changed();
            },
            icon: const Icon(Icons.delete_outline),
          ),
          // Leave room for the + button.
          const SizedBox(width: 64),
        ],
      ),
    );
  }
}
