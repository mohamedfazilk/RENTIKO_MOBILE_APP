import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

final AudioPlayer _audioPlayer = AudioPlayer();

vibrateFn() async {
  await HapticFeedback.lightImpact();
}

vibrateFnSound() async {
  try {
    await HapticFeedback.mediumImpact();
    await HapticFeedback.vibrate();
    await _audioPlayer.stop();
    await _audioPlayer.play(AssetSource('sounds/beep.mp3'));
  } catch (_) {
    await SystemSound.play(SystemSoundType.click);
  }
}
