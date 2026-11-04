import 'dart:typed_data';

import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:wild_music/screen/player.dart';
import 'package:wild_music/storage/theme.dart';
import 'package:wild_music/storage/artwork_storage.dart';

class BannerPlayer extends StatefulWidget {
    const BannerPlayer({
        super.key,
        required this.player,
        required this.songs,
        required this.onQueueChanged
    });

    final AudioPlayer player;
    final List<SongModel> songs;
    final VoidCallback onQueueChanged;

    @override
    State<BannerPlayer> createState() => BannerPlayerState();
}

class BannerPlayerState extends State<BannerPlayer> {
    final DeviceAudioQuery audioQuery = DeviceAudioQuery();

    Uint8List? artwork;
    int? artworkSongId;

    // ==================== COLORS ====================

    Color get background => primaryColor;
    Color get accent => secondColor;

    Color get foreground =>
        ThemeData.estimateBrightnessForColor(background) ==
                Brightness.dark
            ? Colors.white
            : const Color(0xFF17171D);

    Color get muted => foreground.withValues(alpha: 0.55);

    Color get surface => Color.alphaBlend(
        foreground.withValues(alpha: 0.08),
        background,
    );

    Color get accentForeground =>
        ThemeData.estimateBrightnessForColor(accent) ==
                Brightness.dark
            ? Colors.white
            : Colors.black;

    // ==================== SONG HELPERS ====================

    List<String> parseTitle(String title) {
        final pos = title.indexOf(' - ');

        if (pos < 0) return [];

        return [
            title.substring(0, pos).trim(),
            title.substring(pos + 3).trim(),
        ];
    }

    String songTitle(SongModel song) {
        final parsed = parseTitle(song.title);

        return parsed.isEmpty ? song.title : parsed[1];
    }

    String songArtist(SongModel song) {
        final parsed = parseTitle(song.title);

        return parsed.isEmpty
            ? (song.artist ?? 'Неизвестный исполнитель')
            : parsed[0];
    }

    // ==================== ARTWORK ====================

    Future<void> loadArtwork(SongModel song) async {
        artworkSongId = song.id;

        if (mounted) {
            setState(() {
                artwork = null;
            });
        }

        try {
            final result = await ArtworkCache.get(song.id);

            if (!mounted || artworkSongId != song.id) return;

            setState(() {
                artwork = result;
            });
        } catch (error) {
            debugPrint('Ошибка загрузки обложки: $error');
        }
    }

    Widget buildArtwork(SongModel song) {
        final bytes = artworkSongId == song.id ? artwork : null;

        return ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: bytes != null
                    ? Image.memory(
                        bytes,
                        key: ValueKey(song.id),
                        width: 53,
                        height: 53,
                        fit: BoxFit.cover,
                    )
                    : Container(
                        key: ValueKey('empty-${song.id}'),
                        width: 53,
                        height: 53,
                        decoration: BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                    accent.withValues(alpha: 0.25),
                                    surface,
                                ],
                            ),
                        ),
                        child: Icon(
                            Icons.music_note_rounded,
                            color: accent,
                            size: 27,
                        ),
                    ),
            ),
        );
    }

    // ==================== CONTROLS ====================

    Widget buildControlButton({
        required IconData icon,
        required VoidCallback onPressed,
        double size = 26,
        String? tooltip,
    }) {
        return IconButton(
            tooltip: tooltip,
            onPressed: onPressed,
            constraints: const BoxConstraints(
                minWidth: 35,
                minHeight: 42,
            ),
            padding: EdgeInsets.zero,
            icon: Icon(
                icon,
                color: foreground,
                size: size,
            ),
        );
    }

    Widget buildPlayButton() {
        return StreamBuilder<bool>(
            stream: widget.player.playingStream,
            initialData: widget.player.playing,
            builder: (context, snapshot) {
                final playing = snapshot.data ?? false;

                return Material(
                    color: accent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                            if (playing) {
                                widget.player.pause();
                            } else {
                                widget.player.play();
                            }
                        },
                        child: SizedBox(
                            width: 43,
                            height: 43,
                            child: AnimatedSwitcher(
                                duration:
                                    const Duration(milliseconds: 180),
                                child: Icon(
                                    playing
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    key: ValueKey(playing),
                                    color: accentForeground,
                                    size: 29,
                                ),
                            ),
                        ),
                    ),
                );
            },
        );
    }

    // ==================== PROGRESS ====================

    Widget buildProgress() {
        return StreamBuilder<Duration?>(
            stream: widget.player.durationStream,
            initialData: widget.player.duration,
            builder: (context, durationSnapshot) {
                final duration =
                    durationSnapshot.data ?? Duration.zero;

                return StreamBuilder<Duration>(
                    stream: widget.player.positionStream,
                    initialData: widget.player.position,
                    builder: (context, positionSnapshot) {
                        final position =
                            positionSnapshot.data ?? Duration.zero;

                        final maxMs = duration.inMilliseconds;

                        final progress = maxMs > 0
                            ? (position.inMilliseconds / maxMs)
                                .clamp(0.0, 1.0)
                            : 0.0;

                        return ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 3,
                                backgroundColor:
                                    foreground.withValues(alpha: 0.10),
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(accent),
                            ),
                        );
                    },
                );
            },
        );
    }

    // ==================== NAVIGATION ====================

    void openPlayer() {
        Navigator.of(context).push(
            PageRouteBuilder(
                transitionDuration: const Duration(milliseconds: 420),
                reverseTransitionDuration: const Duration(milliseconds: 320),

                pageBuilder: (context, animation, secondaryAnimation) {
                    return PlayerScreen(
                        player: widget.player,
                        songs: widget.songs,
                        onQueueChanged: widget.onQueueChanged,
                    );
                },

                transitionsBuilder: (context, animation, secondaryAnimation, child) {
                    final slide = Tween<Offset>(
                        begin: const Offset(0, 1),
                        end: Offset.zero,
                    ).chain(
                        CurveTween(curve: Curves.easeOutCubic),
                    );

                    return SlideTransition(
                        position: animation.drive(slide),
                        child: child,
                    );
                },
            ),
        );
    }

    // ==================== MAIN UI ====================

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
                    return const SizedBox.shrink();
                }

                final song = widget.songs[index];

                if (artworkSongId != song.id) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && artworkSongId != song.id) {
                            loadArtwork(song);
                        }
                    });
                }

                return Container(
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(21),
                        boxShadow: [
                            BoxShadow(
                                color: Colors.black.withValues(
                                    alpha: 0.15,
                                ),
                                blurRadius: 22,
                                offset: const Offset(0, 6),
                            ),
                        ],
                    ),
                    child: Material(
                        color: surface,
                        borderRadius: BorderRadius.circular(21),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                            onTap: openPlayer,
                            child: Container(
                                decoration: BoxDecoration(
                                    borderRadius:
                                        BorderRadius.circular(21),
                                    border: Border.all(
                                        color: accent.withValues(
                                            alpha: 0.22,
                                        ),
                                        width: 1,
                                    ),
                                ),
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                        Padding(
                                            padding:
                                                const EdgeInsets.fromLTRB(
                                                    11,
                                                    10,
                                                    11,
                                                    10,
                                                ),
                                            child: Row(
                                                children: [
                                                    buildArtwork(song),

                                                    const SizedBox(
                                                        width: 11,
                                                    ),

                                                    Expanded(
                                                        child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            mainAxisSize:
                                                                MainAxisSize.min,
                                                            children: [
                                                                Text(
                                                                    songTitle(
                                                                        song,
                                                                    ),
                                                                    maxLines: 1,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                    style:
                                                                        TextStyle(
                                                                            color:
                                                                                foreground,
                                                                            fontSize:
                                                                                13,
                                                                            fontWeight:
                                                                                FontWeight
                                                                                    .w800,
                                                                        ),
                                                                ),

                                                                const SizedBox(
                                                                    height: 5,
                                                                ),

                                                                Text(
                                                                    songArtist(
                                                                        song,
                                                                    ),
                                                                    maxLines: 1,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                    style:
                                                                        TextStyle(
                                                                            color:
                                                                                muted,
                                                                            fontSize:
                                                                                11,
                                                                        ),
                                                                ),
                                                            ],
                                                        ),
                                                    ),

                                                    const SizedBox(
                                                        width: 5,
                                                    ),

                                                    buildControlButton(
                                                        icon: Icons
                                                            .skip_previous_rounded,
                                                        tooltip:
                                                            'Предыдущий трек',
                                                        onPressed: () {
                                                            widget.player
                                                                .seekToPrevious();
                                                        },
                                                    ),

                                                    buildPlayButton(),

                                                    buildControlButton(
                                                        icon: Icons
                                                            .skip_next_rounded,
                                                        tooltip:
                                                            'Следующий трек',
                                                        onPressed: () {
                                                            widget.player
                                                                .seekToNext();
                                                        },
                                                    ),
                                                ],
                                            ),
                                        ),

                                        buildProgress(),
                                    ],
                                ),
                            ),
                        ),
                    ),
                );
            },
        );
    }
}
