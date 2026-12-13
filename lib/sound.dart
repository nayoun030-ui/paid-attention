import 'package:audioplayers/audioplayers.dart';

import 'widgets/common.dart';

enum Sfx {
  coin,
  fizzle,
  late,
  pop,
  blow;

  static bool enabled = false;
  static final _players = <Sfx, AudioPlayer>{};

  void play() {
    if (!enabled || captureMode) return;
    _play().catchError((_) {});
  }

  Future<void> _play() async {
    final player = _players.putIfAbsent(this, AudioPlayer.new);
    await player.stop();
    await player.play(AssetSource('sfx/$name.wav'), volume: 0.8);
  }
}
