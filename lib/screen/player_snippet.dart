import 'dart:typed_data';

import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:wild_music/screen/player.dart';
import 'package:wild_music/theme.dart';

class BannerPlayer extends StatefulWidget {
    const BannerPlayer({
        super.key,
        required this.player,
        required this.songs,
    });

    final AudioPlayer player;
    final List<SongModel> songs;

    @override
    State<BannerPlayer> createState() => BannerPlayerState();
}


class BannerPlayerState extends State<BannerPlayer> {
    Uint8List? artwork;
    int? artworkSongId;
    final audioQuery = DeviceAudioQuery();

    Widget buildControllButton(
        VoidCallback action,
        IconData icon,
    ) {
        return IconButton(
            onPressed: action,
            icon: Icon(
                icon,
                color: primaryColor,
            ),
        );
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
            artworkSongId = song.id;
            artwork = result;
          });
        } catch (error) {
          debugPrint("Ошибка загрузки обложки: $error");
        }
    }

    List<String> checkTitile(String title) {
        if (title.contains("-")) {
                return title.split("-");
        }
        return [];
    }

    @override
    void initState() {
        super.initState();
    }

    @override
    Widget build(BuildContext context) {
        return StreamBuilder<int?>(
            stream: widget.player.currentIndexStream,
            initialData: widget.player.currentIndex,
            builder: (context, snapshot) {
                final index = snapshot.data;

                if (index == null || index < 0 || index >= widget.songs.length) {
                    return const SizedBox.shrink();
                }

                final song = widget.songs[index];
                final artist = song.artist ?? "";
                if (artworkSongId != song.id) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && artworkSongId != song.id) {
                            loadArtwork(song);
                        }
                    });
                }


                final data = checkTitile(song.title);

                return GestureDetector(
                    onTap: () {
                        Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (context) => PlayerScreen(
                                    player: widget.player,
                                    songs: widget.songs,
                                ),
                            ),
                        );
                    },
                    child: Card(
                        color: secondColor,
                        child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                            ),
                            child: Row(
                                children: [
                                    CircleAvatar(
                                        backgroundColor: primaryColor,
                                        child: artwork != null
                                        ? ClipOval(
                                            child: Image.memory(
                                                artwork!,
                                                width: 40,
                                                height: 40,
                                                fit: BoxFit.cover,
                                            ),
                                        )
                                        : Icon(
                                            Icons.music_note,
                                            color: secondColor,
                                        ),
                                    ),

                                    const SizedBox(width: 10),

                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                                Text(
                                                    data.isEmpty ? song.title : data[1],
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: TextStyle(color: primaryColor),
                                                ),
                                                Text(
                                                    data.isEmpty ? artist : data[0],
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: TextStyle(color: primaryColor),
                                                ),
                                            ],
                                        ),
                                    ),

                                    buildControllButton(
                                        () => widget.player.seekToPrevious(),
                                        Icons.skip_previous_sharp,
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
                                            );
                                        },
                                    ),

                                    buildControllButton(
                                        () => widget.player.seekToNext(),
                                        Icons.skip_next_sharp,
                                    ),
                                ],
                            ),
                        ),
                    ),
                );
            },
        );
    }
}
