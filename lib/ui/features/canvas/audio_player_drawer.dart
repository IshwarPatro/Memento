import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../domain/models/memento_models.dart';
import '../../core/theme.dart';

/// Retro-pixel Audio Tape Deck bottom drawer with Play/Pause, Seek Forward/Back,
/// and scrubber timeline.
Future<void> showAudioPlayerDrawer(BuildContext context, FieldEntry entry) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: MementoTheme.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.zero,
      side: BorderSide(color: MementoTheme.ink, width: 2),
    ),
    builder: (_) => _AudioPlayerDrawerContent(entry: entry),
  );
}

class _AudioPlayerDrawerContent extends StatefulWidget {
  const _AudioPlayerDrawerContent({required this.entry});

  final FieldEntry entry;

  @override
  State<_AudioPlayerDrawerContent> createState() =>
      _AudioPlayerDrawerContentState();
}

class _AudioPlayerDrawerContentState extends State<_AudioPlayerDrawerContent> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;

  PlayerState _playerState = PlayerState.stopped;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String? _error;

  @override
  void initState() {
    super.initState();
    _posSub = _player.onPositionChanged.listen((d) {
      if (mounted) setState(() => _position = d);
    });
    _durSub = _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    _stateSub = _player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _playerState = s);
    });
    _initAndPlay();
  }

  Future<void> _initAndPlay() async {
    try {
      final path = widget.entry.localMediaPath;
      final url = widget.entry.mediaUrl;
      if (!kIsWeb && path != null && File(path).existsSync()) {
        await _player.play(DeviceFileSource(path));
      } else if (url != null && url.isNotEmpty) {
        await _player.play(UrlSource(url));
      } else {
        setState(() {
          _error = 'Audio file not available on this device.';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Playback error: $e');
    }
  }

  Future<void> _togglePlayPause() async {
    if (_playerState == PlayerState.playing) {
      await _player.pause();
    } else if (_playerState == PlayerState.paused) {
      await _player.resume();
    } else {
      await _initAndPlay();
    }
  }

  Future<void> _seekRelative(int deltaSeconds) async {
    final totalMs = _duration.inMilliseconds;
    final targetMs = (_position.inMilliseconds + deltaSeconds * 1000)
        .clamp(0, totalMs > 0 ? totalMs : 0);
    await _player.seek(Duration(milliseconds: targetMs));
  }

  String _fmt(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = _playerState == PlayerState.playing;
    final maxMs =
        _duration.inMilliseconds > 0 ? _duration.inMilliseconds.toDouble() : 1.0;
    final curMs =
        _position.inMilliseconds.toDouble().clamp(0.0, maxMs);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Retro Window Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: MementoTheme.navy,
              border: Border(
                bottom: BorderSide(color: MementoTheme.ink, width: 2),
              ),
            ),
            child: Row(
              children: [
                Container(width: 8, height: 8, color: MementoTheme.parchment),
                const SizedBox(width: 4),
                Container(width: 8, height: 8, color: MementoTheme.leather),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'TAPE DECK // ${widget.entry.title.toUpperCase()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: MementoTheme.monoFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                      color: MementoTheme.parchment,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(
                    Icons.close,
                    size: 18,
                    color: MementoTheme.parchment,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: MementoTheme.rose,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Scrubber Bar & Timestamps
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  decoration: BoxDecoration(
                    color: MementoTheme.sage,
                    border: Border.all(color: MementoTheme.ink, width: 2),
                  ),
                  child: Column(
                    children: [
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: MementoTheme.leather,
                          inactiveTrackColor: MementoTheme.parchment,
                          thumbColor: MementoTheme.navy,
                          trackHeight: 6,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 7,
                          ),
                        ),
                        child: Slider(
                          min: 0,
                          max: maxMs,
                          value: curMs,
                          onChanged: (v) {
                            _player.seek(Duration(milliseconds: v.toInt()));
                          },
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _fmt(_position),
                            style: const TextStyle(
                              fontFamily: MementoTheme.monoFont,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: MementoTheme.ink,
                            ),
                          ),
                          Text(
                            isPlaying ? '● PLAYING' : '■ PAUSED',
                            style: const TextStyle(
                              fontFamily: MementoTheme.monoFont,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: MementoTheme.navy,
                            ),
                          ),
                          Text(
                            _fmt(_duration),
                            style: const TextStyle(
                              fontFamily: MementoTheme.monoFont,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: MementoTheme.ink,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Transport Controls: Back 5s, Play/Pause, Forward 5s
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _seekRelative(-5),
                        icon: const Icon(Icons.replay_5, size: 18),
                        label: const Text('-5S'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Container(
                        decoration: const BoxDecoration(
                          boxShadow: MementoTheme.hardShadow,
                        ),
                        child: FilledButton.icon(
                          onPressed: _togglePlayPause,
                          icon: Icon(
                            isPlaying ? Icons.pause : Icons.play_arrow,
                            size: 20,
                          ),
                          label: Text(isPlaying ? 'PAUSE' : 'PLAY'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _seekRelative(5),
                        icon: const Icon(Icons.forward_5, size: 18),
                        label: const Text('+5S'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
