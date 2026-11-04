import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TTSService {
  static final FlutterTts _tts = FlutterTts();

  /// État observable par l'UI (remplace le bool statique non écouté)
  static final ValueNotifier<bool> isPlaying = ValueNotifier<bool>(false);

  /// Callback d'erreur : affiche enfin les échecs silencieux du moteur TTS
  static void Function(String message)? onError;

  static bool _initialized = false;
  static bool _paused = false;

  /// Article découpé en morceaux + position de lecture (reprise après pause)
  static List<String> _chunks = [];
  static int _chunkIndex = 0;

  /// Les moteurs TTS tronquent les textes longs (~4000 caractères max)
  static const int _maxChunkLength = 1800;

  ////////////////////////////////////////////////////////////
  /// INIT
  ////////////////////////////////////////////////////////////
  static Future<void> init() async {
    if (_initialized) return;

    await _tts.setLanguage("fr-FR");
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    _tts.setStartHandler(() {
      isPlaying.value = true;
    });

    _tts.setCompletionHandler(() {
      // Un morceau est terminé : on enchaîne ou on arrête
      if (_paused) return;

      if (_chunkIndex < _chunks.length - 1) {
        _chunkIndex++;
        _speakCurrentChunk();
      } else {
        // Lecture terminée → on rembobine pour la prochaine fois
        _chunkIndex = 0;
        isPlaying.value = false;
      }
    });

    _tts.setCancelHandler(() {
      // Stop volontaire (pause ou stop) : on garde la position si en pause
      if (!_paused) {
        _chunkIndex = 0;
        isPlaying.value = false;
      }
    });

    _tts.setErrorHandler((message) {
      if (!_paused) {
        _chunkIndex = 0;
        isPlaying.value = false;
      }
      onError?.call(message);
    });

    _initialized = true;
  }

  ////////////////////////////////////////////////////////////
  /// PLAY (ou REPRENDRE si l'article était en pause)
  ////////////////////////////////////////////////////////////
  static Future<void> speak(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;

    await init();

    // Reprise là où on s'était arrêté
    if (_paused && _chunks.isNotEmpty) {
      _paused = false;
      await _speakCurrentChunk();
      return;
    }

    // Nouvelle lecture : on découpe l'article complet
    _chunks = _splitText(clean);
    _chunkIndex = 0;
    _paused = false;

    await _speakCurrentChunk();
  }

  ////////////////////////////////////////////////////////////
  /// PAUSE — compatible Android
  ////////////////////////////////////////////////////////////
  /// flutter_tts.pause() n'existe que sur iOS. Sur Android, on simule
  /// la pause : stop + mémorisation du morceau en cours, puis reprise.
  static Future<void> pause() async {
    _paused = true;
    await _tts.stop();
    isPlaying.value = false;
  }

  ////////////////////////////////////////////////////////////
  /// STOP (rembobine au début)
  ////////////////////////////////////////////////////////////
  static Future<void> stop() async {
    _paused = false;
    _chunkIndex = 0;
    await _tts.stop();
    isPlaying.value = false;
  }

  ////////////////////////////////////////////////////////////
  /// UTILS
  ////////////////////////////////////////////////////////////
  static Future<void> _speakCurrentChunk() async {
    if (_chunkIndex < 0 || _chunkIndex >= _chunks.length) return;
    await _tts.speak(_chunks[_chunkIndex]);
  }

  /// Découpe le texte en morceaux < _maxChunkLength, en respectant
  /// les fins de phrases pour éviter les coupures au milieu d'un mot.
  static List<String> _splitText(String text) {
    final sentences = text
        .replaceAll(RegExp(r'\s+'), ' ')
        .split(RegExp(r'(?<=[.!?])\s+'))
        .where((s) => s.trim().isNotEmpty)
        .toList();

    final chunks = <String>[];
    var current = '';

    for (final sentence in sentences) {
      if (current.length + sentence.length > _maxChunkLength &&
          current.isNotEmpty) {
        chunks.add(current.trim());
        current = '';
      }
      current += '$sentence ';
    }

    if (current.trim().isNotEmpty) {
      chunks.add(current.trim());
    }

    return chunks.isEmpty ? [text] : chunks;
  }
}
