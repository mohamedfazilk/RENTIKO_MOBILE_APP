import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

final AudioPlayer _audioPlayer = AudioPlayer();
const MethodChannel _vibrationChannel = MethodChannel('com.example.rentiko/vibration');

Future<void> triggerVibrationFeedback({int duration = 90}) async {
  if (Platform.isAndroid) {
    try {
      await _vibrationChannel.invokeMethod('vibrate', {'duration': duration});
      return;
    } catch (_) {
      // Fallback if native channel encounters any issue
    }
    await HapticFeedback.heavyImpact();
    await HapticFeedback.vibrate();
  } else if (Platform.isIOS) {
    await HapticFeedback.mediumImpact();
  } else {
    await HapticFeedback.vibrate();
  }
}

vibrateFn() async {
  await triggerVibrationFeedback(duration: 90);
}

vibrateFnSound() async {
  try {
    await triggerVibrationFeedback(duration: 90);
    await _audioPlayer.stop();
    await _audioPlayer.play(AssetSource('sounds/beep.mp3'));
  } catch (_) {
    await SystemSound.play(SystemSoundType.click);
  }
}

