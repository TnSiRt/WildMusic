
import 'dart:typed_data';

import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:wild_music/theme.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.player,
    required this.songs,
  });

  final AudioPlayer player;
  final List<SongModel> songs;

  @override
  State<PlayerScreen> createState() => PlayerScreenState();
}

class PlayerScreenState extends State<PlayerScreen> {
  final audioQuery = DeviceAudioQuery();

  Uint8List? artwork;
  int? artworkSongId;

  String formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  Widget buildControllButton(
    VoidCallback action,
    IconData icon,
    double size,
  ) {
    return IconButton(
      onPressed: action,
      icon: Icon(icon, color: secondColor, size: size),
    );
  }
  List<String> checkTitile(String title) {
    if (title.contains("-")) {
        return title.split("-");
    }
    return [];
  }


  Future<void> loadArtwork(SongModel song) async {
    artworkSongId = song.id;

    setState(() {
      artwork = null;
    });

    try {
      final result = await audioQuery.queryArtwork(
        id: song.id,
        type: ArtworkType.audio,
      );

      if (!mounted || artworkSongId != song.id) return;

      setState(() {
        artwork = result;
      });
    } catch (error) {
      debugPrint("Ошибка загрузки обложки: $error");
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int?>(
      stream: widget.player.currentIndexStream,
      initialData: widget.player.currentIndex,
      builder: (context, snapshot) {
        final index = snapshot.data;

        if (index == null ||
            index < 0 ||
            index >= widget.songs.length) {
          return Scaffold(
            backgroundColor: primaryColor,
            appBar: AppBar(
                backgroundColor: secondColor,
            ),
            body: const Center(
              child: Text("Трек не выбран"),
            ),
          );
        }

        final song = widget.songs[index];

        if (artworkSongId != song.id) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && artworkSongId != song.id) {
              loadArtwork(song);
            }
          });
        }
        
        final data = checkTitile(song.title);

        return Scaffold(
          appBar: AppBar(
            backgroundColor: secondColor,
          ),
          backgroundColor: primaryColor,
          body: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Card(
                    clipBehavior: Clip.antiAlias,
                    color: secondColor,
                    child: SizedBox(
                        width: 350,
                        height: 350,
                        child: artwork != null
                            ? Image.memory(
                                artwork!,
                                fit: BoxFit.cover,
                            )
                        : const Icon(
                            Icons.music_note,
                            size: 80,
                        ),
                    )
                ),
              Column(
                children: [
                  Text(
                    data.isEmpty ? song.title : data[1],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: secondColor
                    ),
                  ),
                  Text(data.isEmpty ? song.artist ?? "" : data[0], style: TextStyle(color: secondColor)),
                ],
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    StreamBuilder<Duration?>(
                      stream: widget.player.durationStream,
                      initialData: widget.player.duration,
                      builder: (context, durationSnapshot) {
                        final duration = durationSnapshot.data ??
                            Duration(
                              milliseconds: song.duration ?? 0,
                            );

                        return StreamBuilder<Duration>(
                          stream: widget.player.positionStream,
                          initialData: widget.player.position,
                          builder: (context, positionSnapshot) {
                            final position =
                                positionSnapshot.data ?? Duration.zero;

                            final maxMs = duration.inMilliseconds;
                            final positionMs = position.inMilliseconds
                                .clamp(0, maxMs);

                            return Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(formatDuration(position),style: TextStyle(color: secondColor),),
                                    Text(formatDuration(duration), style: TextStyle(color: secondColor),),
                                  ],
                                ),
                                Slider(
                                  activeColor: secondColor,
                                  secondaryActiveColor: primaryColor,
                                  min: 0,
                                  max: maxMs > 0
                                      ? maxMs.toDouble()
                                      : 1,
                                  value: positionMs.toDouble(),
                                  onChanged: maxMs > 0
                                      ? (value) {
                                          widget.player.seek(
                                            Duration(
                                              milliseconds: value.round(),
                                            ),
                                          );
                                        }
                                      : null,
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                    StreamBuilder<bool>(
                        stream: widget.player.shuffleModeEnabledStream,
                        initialData: widget.player.shuffleModeEnabled,
                        builder: (context, snapshot) {
                            final enabled = snapshot.data ?? false;

                            return IconButton(
                                onPressed: () {
                                    widget.player.setShuffleModeEnabled(!enabled);
                                },
                                icon: Icon(
                                    Icons.shuffle,
                                    color: enabled ? secondColor : Colors.grey,
                                ),
                            );
                        },
                    ),
                  buildControllButton(
                    () => widget.player.seekToPrevious(),
                    Icons.skip_previous,
                    40,
                  ),

                  StreamBuilder<bool>(
                    stream: widget.player.playingStream,
                    initialData: widget.player.playing,
                    builder: (context, snapshot) {
                      final playing = snapshot.data ?? false;

                      return buildControllButton(
                        () {
                          if (playing) {
                            widget.player.pause();
                          } else {
                            widget.player.play();
                          }
                        },
                        playing ? Icons.pause : Icons.play_arrow,
                        50,
                      );
                    },
                  ),

                  buildControllButton(
                    () => widget.player.seekToNext(),
                    Icons.skip_next,
                    40,
                  ),
                  StreamBuilder(
                    stream: widget.player.loopModeStream,
                    initialData: widget.player.loopMode,
                    builder: (context, snapshot) {
                        final mode = snapshot.data ?? LoopMode.all;
                        return buildControllButton(
                            () {
                                if (mode == LoopMode.all) {
                                    widget.player.setLoopMode(LoopMode.one);
                                } else if (mode == LoopMode.one) {
                                    widget.player.setLoopMode(LoopMode.off);       
                                } else {
                                    widget.player.setLoopMode(LoopMode.all);            
                                }
                            }, 
                            mode == LoopMode.one
                                ? Icons.repeat_one
                                    : mode == LoopMode.off
                                        ? Icons.repeat
                                        : Icons.disabled_by_default, 
                            20
                        );
                    }
                  )
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
