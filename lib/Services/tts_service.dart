import 'package:flutter_tts/flutter_tts.dart';

class TTSService {
  static final FlutterTts _tts = FlutterTts();

  static bool isPlaying = false;

  ////////////////////////////////////////////////////////////
  /// INIT
  ////////////////////////////////////////////////////////////
  static Future<void> init() async {
    await _tts.setLanguage("fr-FR");
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    _tts.setStartHandler(() {
      isPlaying = true;
    });

    _tts.setCompletionHandler(() {
      isPlaying = false;
    });

    _tts.setCancelHandler(() {
      isPlaying = false;
    });
  }

  ////////////////////////////////////////////////////////////
  /// PLAY
  ////////////////////////////////////////////////////////////
  static Future<void> speak(String text) async {
    await _tts.stop();
    await _tts.speak(text);
    isPlaying = true;
  }

  ////////////////////////////////////////////////////////////
  /// STOP
  ////////////////////////////////////////////////////////////
  static Future<void> stop() async {
    await _tts.stop();
    isPlaying = false;
  }

  ////////////////////////////////////////////////////////////
  /// PAUSE
  ////////////////////////////////////////////////////////////
  static Future<void> pause() async {
    await _tts.pause();
    isPlaying = false;
  }
}
