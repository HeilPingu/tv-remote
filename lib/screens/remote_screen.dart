import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../app_settings.dart';
import '../changelog.dart';
import '../icon_fetcher.dart';
import '../models/app_catalog.dart';
import '../drivers/create_driver.dart';
import '../drivers/tv_driver.dart';
import '../models/remote_key.dart';
import '../models/shortcut.dart';
import '../models/tv.dart';
import '../storage.dart';
import '../services/discovery.dart';
import '../services/sleep_alarm.dart';
import '../services/updater.dart';
import '../services/volume_keys.dart';
import 'discovery_screen.dart';
import 'changelog_screen.dart';
import 'channel_sheet.dart';
import 'help_screen.dart';
import 'keyboard_sheet.dart';
import 'touchpad.dart';
import 'update_dialog.dart';
import 'layout_editor_screen.dart';
import 'remote_pad.dart';
import 'settings_screen.dart';
import 'shortcut_tile.dart';
import 'shortcuts_screen.dart';

class RemoteScreen extends StatefulWidget {
  const RemoteScreen({super.key});

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen> {
  TvStore? _store;
  List<Tv> _tvs = [];
  int _currentIndex = 0;
  bool _loading = true;
  TvDriver? _driver;

  Tv? get _tv => _tvs.isEmpty ? null : _tvs[_currentIndex];

  @override
  void initState() {
    super.initState();
    appSettings.addListener(_onDriverChanged); // layout changes → redraw
    VolumeKeys.init();
    VolumeKeys.onPressed =
        (up) => _press(up ? RemoteKey.volumeUp : RemoteKey.volumeDown);
    _load();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _sleepTicker?.cancel();
    VolumeKeys.onPressed = null;
    VolumeKeys.setEnabled(false);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    appSettings.removeListener(_onDriverChanged);
    _driver?.removeListener(_onDriverChanged);
    _driver?.dispose();
    super.dispose();
  }

  // ── Saving / loading ──

  Future<void> _load() async {
    final store = await TvStore.open();
    _store = store;
    _tvs = store.loadTvs();
    _currentIndex = store.loadCurrentIndex();
    if (_currentIndex >= _tvs.length) _currentIndex = 0;
    await _save(); // keeps data from older app versions in the new format

    if (!mounted) return;
    setState(() => _loading = false);
    _applySystemBars();
    _startDriver();
    _restoreSleepTimer();

    // First time opening this version → show "What's new" once.
    if (store.lastSeenVersion != appVersion) {
      await store.setLastSeenVersion(appVersion);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showWhatsNew(context);
      });
    } else {
      _checkForUpdate();
    }
  }

  /// Quietly asks GitHub for a newer version; offers it if there is one.
  Future<void> _checkForUpdate() async {
    try {
      final update = await checkForUpdate();
      if (update != null && mounted) await showUpdateDialog(context, update);
    } catch (_) {
      // No internet or GitHub unreachable: try again next time.
    }
  }

  Future<void> _save() async => _store?.save(_tvs, _currentIndex);

  // ── Driver (the part that talks to the TV) ──

  void _onDriverChanged() {
    // The phone's volume buttons control the TV only while connected.
    VolumeKeys.setEnabled(
        appSettings.volumeKeys && (_driver?.isConnected ?? false));
    if (mounted) setState(() {});
  }

  // ── Sleep timer ──

  Timer? _sleepTimer;
  Timer? _sleepTicker; // refreshes the "turns off in…" text
  DateTime? _sleepAt;
  Tv? _sleepTv;

  Future<void> _setSleepTimer(int? minutes) async {
    _sleepTimer?.cancel();
    _sleepTicker?.cancel();
    await SleepAlarm.cancel();
    final tv = _tv;
    if (minutes == null || tv == null) {
      if (mounted) setState(() => _sleepAt = null);
      return;
    }
    _sleepTv = tv;
    final delay = Duration(minutes: minutes);

    // Android alarm: works even if the app is in the background or closed.
    final scheduled = await SleepAlarm.schedule(tv.ip, delay);
    if (!scheduled) {
      // Fallback: a timer inside the app (only while it stays open).
      _sleepTimer = Timer(delay, _sleepTimerFired);
    }
    if (!mounted) return;
    setState(() => _sleepAt = DateTime.now().add(delay));
    _startSleepTicker();
    _snack('${tv.name} will turn off in $minutes minutes');
  }

  /// Refreshes the "turns off in…" text and hides it when time's up.
  void _startSleepTicker() {
    _sleepTicker?.cancel();
    _sleepTicker = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted) return;
      final at = _sleepAt;
      if (at != null && at.isBefore(DateTime.now())) {
        _sleepTicker?.cancel();
        setState(() => _sleepAt = null);
      } else {
        setState(() {});
      }
    });
  }

  /// A timer set before the app was closed: show its countdown again.
  Future<void> _restoreSleepTimer() async {
    final at = await SleepAlarm.pendingAt();
    if (at == null || !mounted) return;
    setState(() => _sleepAt = at);
    _startSleepTicker();
  }

  Future<void> _sleepTimerFired() async {
    _sleepTicker?.cancel();
    final tv = _sleepTv;
    if (mounted) setState(() => _sleepAt = null);
    if (tv == null) return;

    final current = _driver;
    if (current != null && current.tv == tv) {
      if (!current.isConnected) {
        await current.connect();
        await Future.delayed(const Duration(seconds: 3));
      }
      try {
        await current.powerOff();
      } catch (_) {}
      return;
    }
    // The timer's TV isn't the one on screen: connect to it just for this.
    final temp = createDriver(tv, _save);
    try {
      await temp.connect();
      await Future.delayed(const Duration(seconds: 4));
      await temp.powerOff();
    } catch (_) {
    } finally {
      temp.dispose();
    }
  }

  Future<void> _showSleepTimerMenu() async {
    const options = [15, 30, 45, 60, 90, 120];
    final choice = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text('Sleep timer',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Turns the TV off after…'),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in options)
                  ActionChip(
                    label: Text(m < 60
                        ? '$m min'
                        : '${m ~/ 60} h${m % 60 == 0 ? '' : ' ${m % 60} min'}'),
                    onPressed: () => Navigator.pop(ctx, m),
                  ),
              ],
            ),
            if (_sleepAt != null)
              ListTile(
                leading: const Icon(Icons.timer_off_outlined),
                title: const Text('Cancel the timer'),
                onTap: () => Navigator.pop(ctx, 0),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (choice == null) return;
    _setSleepTimer(choice == 0 ? null : choice);
  }

  /// "▶ Netflix   🔊 ▬▬▬▬── 12" under the status line.
  Widget _nowPlaying(TvDriver driver) {
    final app = driver.currentApp;
    final vol = driver.volume;
    if (app == null && vol == null) return const SizedBox.shrink();
    final small = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (app != null) ...[
            const Icon(Icons.play_circle_outline, size: 16),
            const SizedBox(width: 4),
            Flexible(
              child: Text(app, style: small, overflow: TextOverflow.ellipsis),
            ),
          ],
          if (app != null && vol != null) const SizedBox(width: 16),
          if (vol != null) ...[
            Icon(vol.muted ? Icons.volume_off : Icons.volume_up, size: 16),
            const SizedBox(width: 6),
            SizedBox(
              width: 80,
              child: LinearProgressIndicator(
                value: vol.max == 0 ? 0 : (vol.level / vol.max).clamp(0.0, 1.0).toDouble(),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 6),
            Text(vol.muted ? 'muted' : '${vol.level}', style: small),
          ],
        ],
      ),
    );
  }

  String get _sleepText {
    final at = _sleepAt;
    if (at == null) return '';
    final left = at.difference(DateTime.now());
    final minutes = (left.inSeconds / 60).ceil().clamp(0, 999);
    return 'Turns off in $minutes min';
  }

  /// Creates the right driver for the current TV and connects.
  void _startDriver() {
    final old = _driver;
    old?.removeListener(_onDriverChanged);
    old?.dispose();
    _driver = null;

    final tv = _tv;
    if (tv == null) {
      setState(() {});
      return;
    }
    final driver = createDriver(tv, _save);
    driver.addListener(_onDriverChanged);
    _driver = driver;
    setState(() {});
    driver.connect();
  }

  // ── Buttons ──

  Future<void> _press(RemoteKey key) async {
    final driver = _driver;
    final tv = _tv;
    if (driver == null || tv == null) return;

    // Not a TV key: opens the channel number pad.
    if (key == RemoteKey.channelPad) {
      showChannelSheet(context, driver, tv, _save);
      return;
    }

    if (!driver.isConnected) {
      // Power while the TV is unreachable → it's probably off: wake it.
      if (key == RemoteKey.power) {
        await _wake();
      } else {
        _reconnect(driver);
      }
      return;
    }

    try {
      await driver.sendKey(key);
    } on NotConnectedException {
      _reconnect(driver);
    }
  }

  Future<void> _wake() async {
    final driver = _driver;
    if (driver == null) return;
    HapticFeedback.lightImpact();
    try {
      await driver.wake();
    } catch (e) {
      _snack(_errorText(e));
    }
  }

  /// An app button in the remote: open this TV's shortcut with that name.
  void _launchByName(Tv tv, String name) {
    final app = shortcutNamed(tv.shortcuts, name);
    if (app == null) {
      _snack('$name is not a shortcut on ${tv.name}. '
          'Add it with "Edit shortcuts".');
      return;
    }
    _launch(app);
  }

  // ── Full mode ──

  void _setFullMode(bool on) {
    appSettings.setFullMode(on);
    _applySystemBars();
  }

  /// In full mode the phone's status and navigation bars hide too
  /// (swipe from the edge to see them for a moment).
  void _applySystemBars() {
    SystemChrome.setEnabledSystemUIMode(appSettings.fullMode
        ? SystemUiMode.immersiveSticky
        : SystemUiMode.edgeToEdge);
  }

  /// A small coloured dot: green = connected. Tap to reconnect.
  Widget _connectionDot(TvDriver driver) {
    final connected = driver.isConnected;
    return Tooltip(
      message: driver.status,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: connected ? null : driver.connect,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: connected ? Colors.greenAccent : Colors.redAccent,
                ),
              ),
              if (!connected) ...[
                const SizedBox(width: 6),
                Text(
                  driver.needsPairing ? 'Not paired' : 'Tap to reconnect',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _launch(Shortcut app) async {
    final driver = _driver;
    if (driver == null) return;
    HapticFeedback.lightImpact();
    try {
      await driver.launchApp(app);
    } on NotConnectedException {
      _reconnect(driver);
    } catch (_) {
      _snack('Could not open ${app.name}');
    }
  }

  // ── Shortcut images ──

  Future<void> _shortcutMenu(Tv tv, Shortcut app) async {
    HapticFeedback.mediumImpact();
    final website = catalogAppNamed(app.name)?.website;
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(app.name,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            if (website != null)
              ListTile(
                leading: const Icon(Icons.verified_outlined),
                title: const Text('Use the official icon'),
                subtitle: Text('Downloaded from $website'),
                onTap: () => Navigator.pop(ctx, 'icon'),
              ),
            ListTile(
              leading: const Icon(Icons.travel_explore),
              title: const Text('Get the icon from a website…'),
              onTap: () => Navigator.pop(ctx, 'website'),
            ),
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: const Text('Choose an image from the gallery'),
              onTap: () => Navigator.pop(ctx, 'image'),
            ),
            if (app.imagePath != null)
              ListTile(
                leading: const Icon(Icons.hide_image_outlined),
                title: const Text('Use the colored tile'),
                onTap: () => Navigator.pop(ctx, 'reset'),
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove this shortcut'),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );

    switch (choice) {
      case 'icon':
        await _useWebsiteIcon(app, website!);
      case 'website':
        final typed = await _askWebsite(app);
        if (typed != null) await _useWebsiteIcon(app, typed);
      case 'image':
        await _pickImage(app);
      case 'reset':
        await _setImage(app, null, isIcon: false);
      case 'delete':
        await _deleteImageFile(app.imagePath);
        setState(() => tv.shortcuts.remove(app));
        await _save();
    }
  }

  Future<String?> _askWebsite(Shortcut app) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Icon for ${app.name}'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: "The service's website",
            hintText: 'e.g. nowtv.it',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Get icon'),
          ),
        ],
      ),
    );
  }

  Future<void> _useWebsiteIcon(Shortcut app, String website) async {
    _snack('Downloading the icon…');
    try {
      final result = await downloadWebsiteIcon(website);
      await _setImage(app, result.path, isIcon: true);
      if (result.small) {
        _snack('Only a small icon was found, it may look a bit blurry.');
      }
    } catch (e) {
      _snack('Could not get the icon: ${_errorText(e)}');
    }
  }

  Future<void> _pickImage(Shortcut app) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
      );
      if (picked == null) return;

      // Keep a copy inside the app, so it stays even if the original
      // photo is deleted from the gallery.
      final folder = await shortcutImagesFolder();
      final ext =
          picked.path.contains('.') ? picked.path.split('.').last : 'jpg';
      final dest = '$folder/${DateTime.now().millisecondsSinceEpoch}.$ext';
      await picked.saveTo(dest);
      await _setImage(app, dest, isIcon: false);
    } catch (e) {
      _snack('Could not use that image: ${_errorText(e)}');
    }
  }

  /// Replaces the shortcut's picture (null = back to the colored tile).
  Future<void> _setImage(Shortcut app, String? path,
      {required bool isIcon}) async {
    final old = app.imagePath;
    if (old != null && old != path) await _deleteImageFile(old);
    if (!mounted) return;
    setState(() {
      app.imagePath = path;
      app.imageIsIcon = isIcon;
    });
    await _save();
  }

  Future<void> _deleteImageFile(String? path) async {
    if (path == null) return;
    try {
      await File(path).delete();
    } catch (_) {}
  }

  void _reconnect(TvDriver driver) {
    _snack('Not connected — reconnecting…');
    driver.connect();
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ── Managing TVs ──

  /// Asks for name, IP and type. A null type means "detect automatically".
  Future<({String name, String ip, TvType? type})?> _tvDialog(
      {Tv? existing, String? title}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final ipCtrl = TextEditingController(text: existing?.ip ?? '');
    TvType? type = existing?.type;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(title ?? (existing == null ? 'Add a TV' : 'Edit TV')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  hintText: 'Home, Living room…',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ipCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'IP address',
                  hintText: '192.168.1.50',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TvType?>(
                value: type,
                decoration: const InputDecoration(labelText: 'Type of TV'),
                items: [
                  const DropdownMenuItem(
                      value: null, child: Text('Detect automatically')),
                  for (final t in TvType.values)
                    DropdownMenuItem(value: t, child: Text(t.label)),
                ],
                onChanged: (v) => setDialogState(() => type = v),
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
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) return null;
    final name = nameCtrl.text.trim();
    final ip = ipCtrl.text.trim();
    if (name.isEmpty || ip.isEmpty) return null;
    return (name: name, ip: ip, type: type);
  }

  /// Fills in the type if the user chose "Detect automatically".
  Future<TvType?> _resolveType(String ip, TvType? chosen) async {
    if (chosen != null) return chosen;
    _snack('Detecting the type of TV…');
    final detected = await detectTvType(ip);
    if (detected == null) {
      _snack("Couldn't reach the TV to detect its type. Make sure it's on, "
          'or choose the type yourself.');
    } else {
      _snack('Found: ${detected.label}');
    }
    return detected;
  }

  /// Searches the Wi-Fi, then adds the TV the user picks.
  Future<void> _findTvs() async {
    final found = await Navigator.push<FoundTv>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            DiscoveryScreen(savedIps: {for (final t in _tvs) t.ip}),
      ),
    );
    if (found == null || !mounted) return;

    // Let the user rename it before saving.
    final result = await _tvDialog(
      existing: Tv(name: found.name, ip: found.ip, type: found.type),
      title: 'Add this TV',
    );
    if (result == null) return;
    final tv = Tv(
      name: result.name,
      ip: result.ip,
      type: result.type ?? found.type,
    );
    setState(() {
      _tvs.add(tv);
      _currentIndex = _tvs.length - 1;
    });
    await _save();
    _startDriver();
  }

  Future<void> _addTv() async {
    final result = await _tvDialog();
    if (result == null) return;
    final type = await _resolveType(result.ip, result.type);
    if (type == null) return;

    final tv = Tv(name: result.name, ip: result.ip, type: type);
    setState(() {
      _tvs.add(tv);
      _currentIndex = _tvs.length - 1;
    });
    await _save();
    _startDriver();
  }

  Future<void> _editTv(Tv tv) async {
    final result = await _tvDialog(existing: tv);
    if (result == null) return;
    final type = await _resolveType(result.ip, result.type);
    if (type == null) return;

    setState(() {
      if (tv.ip != result.ip || tv.type != type) {
        // A different TV: forget pairing data.
        tv.data.clear();
        tv.mac = null;
      }
      tv
        ..name = result.name
        ..ip = result.ip
        ..type = type;
    });
    await _save();
    if (tv == _tv) _startDriver();
  }

  // ── Pairing (Android / Google TV) ──

  Future<void> _pair() async {
    final driver = _driver;
    if (driver == null) return;

    try {
      await driver.startPairing();
    } catch (e) {
      driver.setStatus('Pairing failed');
      _snack('Pairing failed: ${_errorText(e)}');
      return;
    }

    while (mounted) {
      final code = await _askPairingCode();
      if (code == null) {
        await driver.cancelPairing();
        return;
      }
      try {
        await driver.finishPairing(code);
        _snack('Paired ✓');
        return;
      } on PairingCodeException catch (e) {
        _snack(e.message); // wrong code: ask again
      } catch (e) {
        driver.setStatus('Pairing failed');
        _snack('Pairing failed: ${_errorText(e)}');
        return;
      }
    }
  }

  Future<String?> _askPairingCode() {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Code on the TV'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          maxLength: 6,
          style: const TextStyle(fontSize: 28, letterSpacing: 6),
          textAlign: TextAlign.center,
          decoration: const InputDecoration(hintText: 'A1B2C3'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Pair'),
          ),
        ],
      ),
    );
  }

  String _errorText(Object e) =>
      e.toString().replaceFirst('Exception: ', '');

  Future<void> _deleteTv(Tv tv) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${tv.name}?'),
        content: const Text('Its shortcuts will be deleted too.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final wasCurrent = tv == _tv;
    final current = _tv;
    setState(() {
      _tvs.remove(tv);
      _currentIndex = wasCurrent ? 0 : _tvs.indexOf(current!);
      if (_currentIndex < 0) _currentIndex = 0;
    });
    await _save();
    if (wasCurrent) _startDriver();
  }

  Future<void> _selectTv(int index) async {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
    await _save();
    _startDriver();
  }

  void _showTvPicker() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text('Your TVs',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            for (var i = 0; i < _tvs.length; i++)
              ListTile(
                leading:
                    Icon(i == _currentIndex ? Icons.tv : Icons.tv_outlined),
                selected: i == _currentIndex,
                title: Text(_tvs[i].name),
                subtitle: Text('${_tvs[i].type.label} · ${_tvs[i].ip}'),
                onTap: () {
                  Navigator.pop(ctx);
                  _selectTv(i);
                },
                trailing: PopupMenuButton<String>(
                  onSelected: (choice) {
                    final tv = _tvs[i];
                    Navigator.pop(ctx);
                    if (choice == 'edit') {
                      _editTv(tv);
                    } else {
                      _deleteTv(tv);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ),
            if (_tv != null)
              ListTile(
                leading: const Icon(Icons.help_outline),
                title: Text('How to set up a ${_tv!.type.label} TV'),
                onTap: () {
                  Navigator.pop(ctx);
                  openGuide(context, _tv!.type.name);
                },
              ),
            ListTile(
              leading: const Icon(Icons.wifi_find),
              title: const Text('Find TVs on the Wi-Fi'),
              onTap: () {
                Navigator.pop(ctx);
                _findTvs();
              },
            ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Add a TV by IP address'),
              onTap: () {
                Navigator.pop(ctx);
                _addTv();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openShortcuts(Tv tv, TvDriver driver) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShortcutsScreen(
          tv: tv,
          loadApps: driver.discoverApps,
          onChanged: _save,
          hint: driver.shortcutsHint,
          manualIdLabel: driver.manualAppIdLabel,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  // ── UI ──

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final tv = _tv;
    final driver = _driver;
    if (tv == null || driver == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('TV Remote')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.tv, size: 64),
              const SizedBox(height: 16),
              const Text('No TVs saved yet'),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _findTvs,
                icon: const Icon(Icons.wifi_find),
                label: const Text('Find TVs on the Wi-Fi'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _addTv,
                child: const Text('Add a TV by IP address'),
              ),
            ],
          ),
        ),
      );
    }


    final full = appSettings.fullMode;
    final inRemote = appSettings.shortcutsInRemote;
    // In touchpad mode app buttons aren't visible, so keep the tiles.
    final showTiles = !inRemote || appSettings.useTouchpad;

    Widget pad() => appSettings.useTouchpad
        ? Touchpad(onKey: _press)
        : RemotePad(
            layout: appSettings.layout,
            onPress: _press,
            onApp: (name) => _launchByName(tv, name),
            apps: tv.shortcuts,
            showApps: inRemote,
          );

    Widget tiles() => GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.1,
          children: [
            for (final app in tv.shortcuts)
              ShortcutTile(
                app: app,
                onTap: () => _launch(app),
                onLongPress: () => _shortcutMenu(tv, app),
              ),
          ],
        );

    // ── Full mode: only the remote ──
    if (full) {
      return Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              // Centred both ways; scrolls only if it doesn't fit.
              LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 44, 16, 16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (box.maxHeight - 60).clamp(0.0, double.infinity),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            pad(),
                            if (showTiles && tv.shortcuts.isNotEmpty) ...[
                              const SizedBox(height: 24),
                              tiles(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(top: 6, left: 12, child: _connectionDot(driver)),
              Positioned(
                top: 0,
                right: 4,
                child: IconButton(
                  tooltip: 'Exit full mode',
                  onPressed: () => _setFullMode(false),
                  icon: const Icon(Icons.fullscreen_exit),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        // Tap the TV name to switch TV / add / edit / delete.
        title: InkWell(
          onTap: _showTvPicker,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                    child: Text(tv.name, overflow: TextOverflow.ellipsis)),
                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Full mode',
            onPressed: () => _setFullMode(true),
            icon: const Icon(Icons.fullscreen),
          ),
          IconButton(
            tooltip: 'Sleep timer',
            onPressed: _showSleepTimerMenu,
            icon: Icon(_sleepAt == null
                ? Icons.bedtime_outlined
                : Icons.bedtime),
          ),
          IconButton(
            tooltip: 'Reconnect',
            onPressed: driver.connect,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => SettingsScreen(apps: tv.shortcuts)),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(driver.status, textAlign: TextAlign.center),
            _nowPlaying(driver),
            if (driver.needsPairing) ...[
              const SizedBox(height: 12),
              Center(
                child: FilledButton.icon(
                  onPressed: _pair,
                  icon: const Icon(Icons.link),
                  label: const Text('Pair with TV'),
                ),
              ),
            ],
            if (_sleepAt != null) ...[
              const SizedBox(height: 8),
              Center(
                child: InputChip(
                  avatar: const Icon(Icons.bedtime, size: 18),
                  label: Text(_sleepText),
                  onPressed: _showSleepTimerMenu,
                  onDeleted: () => _setSleepTimer(null),
                ),
              ),
            ],
            const SizedBox(height: 12),

            // Buttons / touchpad switch, keyboard and voice.
            Row(
              children: [
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.apps),
                      tooltip: 'Buttons',
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.touch_app_outlined),
                      tooltip: 'Touchpad',
                    ),
                  ],
                  selected: {appSettings.useTouchpad},
                  onSelectionChanged: (s) =>
                      appSettings.setUseTouchpad(s.first),
                ),
                const Spacer(),
                IconButton.filledTonal(
                  tooltip: 'Channel number',
                  onPressed: () => showChannelSheet(context, driver, tv, _save),
                  icon: const Icon(Icons.dialpad),
                ),
                const SizedBox(width: 8),
                if (appSettings.showTyping) ...[
                  IconButton.filledTonal(
                    tooltip: 'Keyboard',
                    onPressed: () => showKeyboardSheet(context, driver),
                    icon: const Icon(Icons.keyboard_outlined),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Voice search',
                    onPressed: () => showKeyboardSheet(context, driver,
                        startWithVoice: true),
                    icon: const Icon(Icons.mic_none),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

            pad(),
            Row(
              children: [
                if (inRemote)
                  TextButton.icon(
                    onPressed: () => _openShortcuts(tv, driver),
                    icon: const Icon(Icons.apps_outlined),
                    label: const Text('Edit shortcuts'),
                  ),
                const Spacer(),
                if (!appSettings.useTouchpad)
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              LayoutEditorScreen(apps: tv.shortcuts)),
                    ),
                    icon: const Icon(Icons.dashboard_customize_outlined),
                    label: const Text('Customize buttons'),
                  ),
              ],
            ),

            if (showTiles) ...[
              const SizedBox(height: 24),
              // Shortcuts for this TV
              Row(
                children: [
                  const Text('Shortcuts',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _openShortcuts(tv, driver),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (tv.shortcuts.isEmpty)
                const Text(
                    'No shortcuts for this TV yet. Tap Edit to add some.')
              else ...[
                tiles(),
                const SizedBox(height: 8),
                Text(
                  'Long-press a shortcut to change its image or remove it.',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
