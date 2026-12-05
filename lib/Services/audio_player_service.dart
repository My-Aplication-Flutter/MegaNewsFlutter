import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioPlayerService extends ChangeNotifier {
  AudioPlayerService._();

  static final AudioPlayerService instance = AudioPlayerService._();

  final AudioPlayer _player = AudioPlayer();

  bool _initialized = false;
  bool _isPlaying = false;
  bool _isLoading = false;
  bool _isMuted = false;
  bool _isLooping = true; // Activé par défaut

  double _volume = 0.65;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  bool get isMuted => _isMuted;
  bool get isLooping => _isLooping;
  double get volume => _volume;
  Duration get position => _position;
  Duration get duration => _duration;

  Future<void> init() async {
    if (_initialized) return;

    _initialized = true;

    await _player.setReleaseMode(
      _isLooping ? ReleaseMode.loop : ReleaseMode.release,
    );
    await _player.setVolume(_volume);

    _player.onPlayerStateChanged.listen((state) {
      _isPlaying = state == PlayerState.playing;
      _isLoading = state == PlayerState.playing || state == PlayerState.paused;
      notifyListeners();
    });

    _player.onPositionChanged.listen((value) {
      _position = value;
      notifyListeners();
    });

    _player.onDurationChanged.listen((value) {
      _duration = value;
      notifyListeners();
    });

    _player.onPlayerComplete.listen((_) {
      _position = Duration.zero;
      notifyListeners();
    });
  }

  /// Lecture d'un fichier audio hébergé en ligne (MP3, M4A...)
  Future<void> playUrl(String url) async {
    await init();

    _isLoading = true;
    notifyListeners();

    try {
      await _player.play(
        UrlSource(url),
      );
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> play() async {
    await init();

    if (_isPlaying) return;

    _isLoading = true;
    notifyListeners();

    try {
      await _player.play(
        AssetSource('sounds/deep-meditation-arabic-music-calm.m4a'),
      );
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> pause() async {
    await _player.pause();
  }

  Future<void> resume() async {
    await _player.resume();
  }

  Future<void> stop() async {
    await _player.stop();

    _position = Duration.zero;
    _isPlaying = false;
    notifyListeners();
  }

  Future<void> togglePlay() async {
    if (_isPlaying) {
      await pause();
    } else if (_position > Duration.zero) {
      await resume();
    } else {
      await play();
    }
  }

  /// Active ou désactive la répétition continue du MP3.
  Future<void> toggleLoop() async {
    await init();

    _isLooping = !_isLooping;

    await _player.setReleaseMode(
      _isLooping ? ReleaseMode.loop : ReleaseMode.release,
    );

    notifyListeners();
  }

  /// Permet également de définir directement le mode de répétition.
  Future<void> setLooping(bool value) async {
    await init();

    _isLooping = value;

    await _player.setReleaseMode(
      _isLooping ? ReleaseMode.loop : ReleaseMode.release,
    );

    notifyListeners();
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0).toDouble();
    _isMuted = _volume == 0;

    await _player.setVolume(_volume);
    notifyListeners();
  }

  Future<void> toggleMute() async {
    if (_isMuted) {
      _isMuted = false;
      _volume = 0.65;
    } else {
      _isMuted = true;
    }

    await _player.setVolume(_isMuted ? 0 : _volume);
    notifyListeners();
  }

  Future<void> seek(Duration value) async {
    await _player.seek(value);
  }

  String formatDuration(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');

    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');

    return '$minutes:$seconds';
  }
}
