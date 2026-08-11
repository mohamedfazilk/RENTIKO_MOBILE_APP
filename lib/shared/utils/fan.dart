import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

final AudioPlayer _audioPlayer = AudioPlayer();

vibrateFn() async {
  if (Platform.isIOS) {
    await HapticFeedback.lightImpact();
  } else {
    await HapticFeedback.mediumImpact();
    await HapticFeedback.vibrate();
  }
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
