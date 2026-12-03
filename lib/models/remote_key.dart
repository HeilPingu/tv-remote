import 'package:flutter/material.dart';

/// The buttons of the remote, independent of the TV brand.
/// Every driver translates these into its own TV's codes.
enum RemoteKey {
  power,
  home,
  back,
  up,
  down,
  left,
  right,
  ok,
  volumeUp,
  volumeDown,
  mute,
  channelUp,
  channelDown,
  source,
  play,
  pause,
  rewind,
  fastForward,
  menu,
  info,
  guide,
  num0,
  num1,
  num2,
  num3,
  num4,
  num5,
  num6,
  num7,
  num8,
  num9,
  channelPad, // opens the panel to type a channel number
}

/// How a button looks: an icon, or a short text.
class RemoteKeyInfo {
  const RemoteKeyInfo(this.name, {this.icon, this.text});

  final String name;
  final IconData? icon;
  final String? text;
}

extension RemoteKeyDisplay on RemoteKey {
  RemoteKeyInfo get info => switch (this) {
        RemoteKey.power =>
          const RemoteKeyInfo('Power', icon: Icons.power_settings_new),
        RemoteKey.home => const RemoteKeyInfo('Home', icon: Icons.home),
        RemoteKey.back => const RemoteKeyInfo('Back', icon: Icons.arrow_back),
        RemoteKey.up =>
          const RemoteKeyInfo('Up', icon: Icons.keyboard_arrow_up),
        RemoteKey.down =>
          const RemoteKeyInfo('Down', icon: Icons.keyboard_arrow_down),
        RemoteKey.left =>
          const RemoteKeyInfo('Left', icon: Icons.keyboard_arrow_left),
        RemoteKey.right =>
          const RemoteKeyInfo('Right', icon: Icons.keyboard_arrow_right),
        RemoteKey.ok => const RemoteKeyInfo('OK', text: 'OK'),
        RemoteKey.volumeUp =>
          const RemoteKeyInfo('Volume +', icon: Icons.volume_up),
        RemoteKey.volumeDown =>
          const RemoteKeyInfo('Volume −', icon: Icons.volume_down),
        RemoteKey.mute => const RemoteKeyInfo('Mute', icon: Icons.volume_off),
        RemoteKey.channelUp => const RemoteKeyInfo('Channel +', text: 'CH+'),
        RemoteKey.channelDown =>
          const RemoteKeyInfo('Channel −', text: 'CH−'),
        RemoteKey.source => const RemoteKeyInfo('Source', icon: Icons.input),
        RemoteKey.play => const RemoteKeyInfo('Play', icon: Icons.play_arrow),
        RemoteKey.pause => const RemoteKeyInfo('Pause', icon: Icons.pause),
        RemoteKey.rewind =>
          const RemoteKeyInfo('Rewind', icon: Icons.fast_rewind),
        RemoteKey.fastForward =>
          const RemoteKeyInfo('Fast forward', icon: Icons.fast_forward),
        RemoteKey.menu => const RemoteKeyInfo('Menu', icon: Icons.menu),
        RemoteKey.info => const RemoteKeyInfo('Info', icon: Icons.info_outline),
        RemoteKey.guide => const RemoteKeyInfo('Guide', icon: Icons.view_list),
        RemoteKey.num0 => const RemoteKeyInfo('0', text: '0'),
        RemoteKey.num1 => const RemoteKeyInfo('1', text: '1'),
        RemoteKey.num2 => const RemoteKeyInfo('2', text: '2'),
        RemoteKey.num3 => const RemoteKeyInfo('3', text: '3'),
        RemoteKey.num4 => const RemoteKeyInfo('4', text: '4'),
        RemoteKey.num5 => const RemoteKeyInfo('5', text: '5'),
        RemoteKey.num6 => const RemoteKeyInfo('6', text: '6'),
        RemoteKey.num7 => const RemoteKeyInfo('7', text: '7'),
        RemoteKey.num8 => const RemoteKeyInfo('8', text: '8'),
        RemoteKey.num9 => const RemoteKeyInfo('9', text: '9'),
        RemoteKey.channelPad =>
          const RemoteKeyInfo('Channel number', icon: Icons.dialpad),
      };
}
