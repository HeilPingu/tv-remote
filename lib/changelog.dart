/// The app's version and the list of every update.
///
/// For every new update: raise [appVersion] and add an entry at the TOP
/// of [changelog]. The app shows it once, the first time it's opened
/// after updating.

const appVersion = '2.4.0';

class ChangelogEntry {
  const ChangelogEntry(this.version, this.date, this.changes);

  final String version;
  final String date;
  final List<String> changes;
}

const List<ChangelogEntry> changelog = [
  ChangelogEntry('2.4.0', '3 Dec 2026', [
    'Channel number: tap the 123 pad above the remote, type the number, Go. '
        'The last channels used appear as quick buttons',
    'The channel pad can also be placed in the remote (Customize buttons)',
    'Help & setup guides in Settings, in Italian, English, French and '
        'Spanish: getting started, Samsung, Android / Google TV, Roku, LG, '
        'using the remote, customizing, troubleshooting',
    'The TV list has a link to the setup guide for the current TV',
  ]),
  ChangelogEntry('2.3.0', '2 Dec 2026', [
    'New: Roku TVs and Roku sticks (buttons, apps, typing, what is on)',
    'New: LG TVs with webOS (buttons, apps, volume, typing, power on/off)',
    'Find TVs now also finds Roku and LG TVs',
    'Fixed: the sleep timer now really turns the TV off, even with the '
        'app in the background or the phone asleep',
    'Fixed: in full mode the remote is centred on the screen',
  ]),
  ChangelogEntry('2.2.0', '30 Nov 2026', [
    'Updates from GitHub: when a new version is out, the app offers it '
        'when you open it',
    'Settings → Check for updates',
    'The app is now built and published automatically on GitHub',
  ]),
  ChangelogEntry('2.1.0', '29 Nov 2026', [
    'Fixed: on Google TV, Netflix, YouTube, Prime Video, Disney+ and Plex '
        'shortcuts no longer drop the connection',
    'Shortcuts can now be buttons inside the remote: choose in Settings, '
        'then place them in Customize buttons',
    'Buttons feel alive: they sink, light up and bounce back, with '
        'different vibrations for power/OK and a tick while holding',
    'Full mode: only the remote on screen (the icon at the top)',
    'Option to hide the keyboard and microphone buttons',
  ]),
  ChangelogEntry('2.0.1', '24 Nov 2026', [
    'If the TV drops the connection, the app reconnects by itself',
    'Turning a Samsung TV on tries harder: keeps calling it for 12 seconds, '
        'then tries to connect 5 times',
    'New Settings → Connection log, to find and fix problems',
  ]),
  ChangelogEntry('2.0.0', '23 Nov 2026', [
    'Find TVs: the app searches the Wi-Fi for Samsung and Android / '
        'Google TVs, no need to type the IP',
    'Shows which app is open on the TV',
    'Shows the TV volume level (and if it is muted)',
  ]),
  ChangelogEntry('1.9.0', '23 Nov 2026', [
    'Hold volume, arrows or channel buttons to repeat, like a real remote',
    "The phone's volume buttons control the TV (can be turned off in Settings)",
    'Touchpad mode: swipe to move, tap for OK',
    'Keyboard: type on the phone into the TV search box',
    'Voice search: speak, and the words are typed on the TV',
    'Sleep timer: turns the TV off after 15 minutes to 2 hours',
  ]),
  ChangelogEntry('1.8.0', '23 Nov 2026', [
    'Shortcuts can show the official icon of the service, without the name',
    'New shortcuts get their official icon automatically',
    'Long-press a shortcut: "Use the official icon", or get the icon from '
        'any website (e.g. nowtv.it)',
    'Shortcuts editor: one button to add official icons to all shortcuts',
    'Added NOW and Mediaset Infinity to the known apps',
  ]),
  ChangelogEntry('1.7.0', '23 Nov 2026', [
    'New "Button size" slider in Customize buttons: make all buttons '
        'smaller so the whole remote fits on the screen, or bigger',
    'Fixed the "Phone\'s colors" theme',
  ]),
  ChangelogEntry('1.6.0', '23 Nov 2026', [
    'Customize the remote: move, add and remove buttons',
    'Two layout modes: Grid (tidy, snaps into place) or Free '
        '(anywhere, any size)',
    'Reset button to go back to the original layout',
    'New buttons: play, pause, rewind, fast forward, menu, info, guide, '
        'numbers 0–9',
    "Themes: 7 ready-made themes, or your phone's own colors",
  ]),
  ChangelogEntry('1.5.0', '23 Nov 2026', [
    'New "What\'s new" screen with the full list of updates',
    'New Settings screen (tap the gear at the top)',
    'Shortcuts are now colored tiles with an icon',
    'Long-press a shortcut to give it your own image from the gallery, '
        'go back to the default tile, or remove it',
  ]),
  ChangelogEntry('1.4.0', '20 Nov 2026', [
    'Android TV and Google TV support (TCL, Sony, Philips, Hisense…)',
    'Pairing with the code shown on the TV',
    'The type of TV is detected automatically when you add one',
    'Shortcuts for Android / Google TV, using the app package name',
  ]),
  ChangelogEntry('1.3.0', '20 Nov 2026', [
    'New internal structure, ready for more TV brands',
    'The TV list shows the type of each TV',
  ]),
  ChangelogEntry('1.2.0', '19 Nov 2026', [
    'Save more than one TV and switch between them',
    'App shortcuts, different for each TV',
    'Automatic search of the apps installed on Samsung TVs',
    'Add shortcuts manually with the app ID',
    'More reliable opening of apps',
  ]),
  ChangelogEntry('1.1.0', '19 Nov 2026', [
    'Turn the TV on from the app (Wake-on-LAN)',
  ]),
  ChangelogEntry('1.0.0', '19 Nov 2026', [
    'First version: remote for Samsung TVs',
    'Power, home, back, arrows, OK, volume, mute, channels, source',
    'Remembers the TV and connects by itself',
  ]),
];
