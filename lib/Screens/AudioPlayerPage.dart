import 'package:flutter/material.dart';
import '../Services/audio_player_service.dart';

class AudioPlayerPage extends StatefulWidget {
  const AudioPlayerPage({super.key});

  @override
  State<AudioPlayerPage> createState() => _AudioPlayerPageState();
}

class _AudioPlayerPageState extends State<AudioPlayerPage> {
  final AudioPlayerService audio = AudioPlayerService.instance;

  @override
  void initState() {
    super.initState();
    audio.init();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text('Lecteur audio'),
        backgroundColor: const Color(0xFF0F766E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: AnimatedBuilder(
        animation: audio,
        builder: (context, child) {
          final duration = audio.duration.inMilliseconds.toDouble();

          final position = audio.position.inMilliseconds.toDouble();

          final progress =
              duration > 0 ? position.clamp(0.0, duration).toDouble() : 0.0;

          return Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF0F766E),
                        Color(0xFF14B8A6),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(35),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F766E).withOpacity(0.25),
                        blurRadius: 30,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.headphones_rounded,
                    size: 110,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 35),
                const Text(
                  'MEGA NEWS AUDIO',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Votre ambiance sonore',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 35),
                Slider(
                  value: progress,
                  max: duration > 0 ? duration : 1,
                  onChanged: duration > 0
                      ? (value) {
                          audio.seek(
                            Duration(
                              milliseconds: value.toInt(),
                            ),
                          );
                        }
                      : null,
                  activeColor: const Color(0xFF0F766E),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(audio.formatDuration(audio.position)),
                    Text(audio.formatDuration(audio.duration)),
                  ],
                ),
                const SizedBox(height: 20),

                // Bouton pour activer/désactiver la lecture en boucle
                OutlinedButton.icon(
                  onPressed: audio.toggleLoop,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: audio.isLooping
                        ? const Color(0xFF0F766E)
                        : Colors.grey.shade700,
                    side: BorderSide(
                      color: audio.isLooping
                          ? const Color(0xFF0F766E)
                          : Colors.grey.shade400,
                    ),
                    backgroundColor: audio.isLooping
                        ? const Color(0xFF0F766E).withOpacity(0.08)
                        : Colors.transparent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(
                    audio.isLooping
                        ? Icons.repeat_rounded
                        : Icons.repeat_one_rounded,
                  ),
                  label: Text(
                    audio.isLooping
                        ? 'Boucle continue activée'
                        : 'Boucle continue désactivée',
                  ),
                ),

                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: audio.toggleMute,
                      icon: Icon(
                        audio.isMuted ? Icons.volume_off : Icons.volume_up,
                      ),
                    ),
                    const SizedBox(width: 20),
                    IconButton(
                      onPressed: audio.stop,
                      icon: const Icon(
                        Icons.stop_circle_outlined,
                        size: 35,
                      ),
                    ),
                    const SizedBox(width: 20),
                    GestureDetector(
                      onTap: audio.togglePlay,
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0F766E),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          audio.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 45,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Row(
                  children: [
                    const Icon(
                      Icons.volume_down_rounded,
                      color: Colors.grey,
                    ),
                    Expanded(
                      child: Slider(
                        value: audio.volume,
                        min: 0,
                        max: 1,
                        onChanged: audio.setVolume,
                        activeColor: const Color(0xFF0F766E),
                      ),
                    ),
                    const Icon(
                      Icons.volume_up_rounded,
                      color: Colors.grey,
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Text(
                  audio.isPlaying ? 'Lecture en cours' : 'Lecteur en pause',
                  style: TextStyle(
                    color:
                        audio.isPlaying ? const Color(0xFF0F766E) : Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
