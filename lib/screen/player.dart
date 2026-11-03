import 'dart:math' as math;
import 'dart:typed_data';

import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:wild_music/storage/theme.dart';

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
    final DeviceAudioQuery audioQuery = DeviceAudioQuery();

    Uint8List? artwork;
    int? artworkSongId;

    Duration? dragPosition;

    // ==================== THEME ====================

    Color get background => primaryColor;
    Color get accent => secondColor;

    Color get foreground =>
        ThemeData.estimateBrightnessForColor(background) ==
                Brightness.dark
            ? Colors.white
            : const Color(0xFF17171D);

    Color get muted => foreground.withValues(alpha: 0.55);

    Color get surface => Color.alphaBlend(
        foreground.withValues(alpha: 0.06),
        background,
    );

    Color get accentForeground =>
        ThemeData.estimateBrightnessForColor(accent) ==
                Brightness.dark
            ? Colors.white
            : Colors.black;

    // ==================== HELPERS ====================

    String formatDuration(Duration duration) {
        final minutes = duration.inMinutes;
        final seconds = duration.inSeconds.remainder(60);

        return '$minutes:${seconds.toString().padLeft(2, '0')}';
    }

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
            final result = await audioQuery.queryArtwork(
                id: song.id,
                type: ArtworkType.audio,
            );

            if (!mounted || artworkSongId != song.id) return;

            setState(() {
                artwork = result;
            });
        } catch (error) {
            debugPrint('Ошибка загрузки обложки: $error');
        }
    }

    // ==================== CONTROLS ====================

    Widget controlButton({
        required IconData icon,
        required VoidCallback onPressed,
        double size = 30,
        bool active = true,
        String? tooltip,
    }) {
        return IconButton(
            tooltip: tooltip,
            onPressed: onPressed,
            icon: Icon(
                icon,
                size: size,
                color: active ? foreground : muted,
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
                    elevation: 0,
                    borderRadius: BorderRadius.circular(25),
                    child: InkWell(
                        borderRadius: BorderRadius.circular(25),
                        onTap: () {
                            if (playing) {
                                widget.player.pause();
                            } else {
                                widget.player.play();
                            }
                        },
                        child: Container(
                            width: 76,
                            height: 76,
                            alignment: Alignment.center,
                            child: AnimatedSwitcher(
                                duration:
                                    const Duration(milliseconds: 180),
                                child: Icon(
                                    playing
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    key: ValueKey(playing),
                                    size: 42,
                                    color: accentForeground,
                                ),
                            ),
                        ),
                    ),
                );
            },
        );
    }

    Widget buildShuffleButton() {
        return StreamBuilder<bool>(
            stream: widget.player.shuffleModeEnabledStream,
            initialData: widget.player.shuffleModeEnabled,
            builder: (context, snapshot) {
                final enabled = snapshot.data ?? false;

                return IconButton(
                    tooltip: enabled
                        ? 'Выключить перемешивание'
                        : 'Перемешать треки',
                    onPressed: () {
                        widget.player.setShuffleModeEnabled(!enabled);
                    },
                    icon: Icon(
                        Icons.shuffle_rounded,
                        size: 23,
                        color: enabled ? accent : muted,
                    ),
                );
            },
        );
    }

    Widget buildRepeatButton() {
        return StreamBuilder<LoopMode>(
            stream: widget.player.loopModeStream,
            initialData: widget.player.loopMode,
            builder: (context, snapshot) {
                final mode = snapshot.data ?? LoopMode.off;

                final nextMode = switch (mode) {
                    LoopMode.off => LoopMode.all,
                    LoopMode.all => LoopMode.one,
                    LoopMode.one => LoopMode.off,
                };

                final icon = mode == LoopMode.one
                    ? Icons.repeat_one_rounded
                    : Icons.repeat_rounded;

                final label = switch (mode) {
                    LoopMode.off => 'Повтор выключен',
                    LoopMode.all => 'Повтор всей очереди',
                    LoopMode.one => 'Повтор одного трека',
                };

                return IconButton(
                    tooltip: label,
                    onPressed: () {
                        widget.player.setLoopMode(nextMode);
                    },
                    icon: Icon(
                        icon,
                        size: 23,
                        color: mode == LoopMode.off
                            ? muted
                            : accent,
                    ),
                );
            },
        );
    }

    Widget buildControls() {
        return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
                buildShuffleButton(),

                controlButton(
                    icon: Icons.skip_previous_rounded,
                    size: 37,
                    tooltip: 'Предыдущий трек',
                    onPressed: () {
                        widget.player.seekToPrevious();
                    },
                ),

                buildPlayButton(),

                controlButton(
                    icon: Icons.skip_next_rounded,
                    size: 37,
                    tooltip: 'Следующий трек',
                    onPressed: () {
                        widget.player.seekToNext();
                    },
                ),

                buildRepeatButton(),
            ],
        );
    }

    // ==================== PROGRESS ====================

    Widget buildProgress(SongModel song) {
        return StreamBuilder<Duration?>(
            stream: widget.player.durationStream,
            initialData: widget.player.duration,
            builder: (context, durationSnapshot) {
                final duration = durationSnapshot.data ??
                    Duration(milliseconds: song.duration ?? 0);

                return StreamBuilder<Duration>(
                    stream: widget.player.positionStream,
                    initialData: widget.player.position,
                    builder: (context, positionSnapshot) {
                        final position =
                            dragPosition ??
                            positionSnapshot.data ??
                            Duration.zero;

                        final maxMs = duration.inMilliseconds;

                        final positionMs = position.inMilliseconds.clamp(
                            0,
                            maxMs > 0 ? maxMs : 0,
                        );

                        return Column(
                            children: [
                                SliderTheme(
                                    data: SliderTheme.of(context).copyWith(
                                        trackHeight: 4,
                                        activeTrackColor: accent,
                                        inactiveTrackColor:
                                            foreground.withValues(
                                                alpha: 0.14,
                                            ),
                                        thumbColor: accent,
                                        overlayColor:
                                            accent.withValues(alpha: 0.12),
                                        thumbShape:
                                            const RoundSliderThumbShape(
                                                enabledThumbRadius: 6,
                                            ),
                                        overlayShape:
                                            const RoundSliderOverlayShape(
                                                overlayRadius: 15,
                                            ),
                                    ),
                                    child: Slider(
                                        min: 0,
                                        max: maxMs > 0
                                            ? maxMs.toDouble()
                                            : 1.0,
                                        value: positionMs.toDouble(),
                                        onChanged: maxMs > 0
                                            ? (value) {
                                                setState(() {
                                                    dragPosition = Duration(
                                                        milliseconds:
                                                            value.round(),
                                                    );
                                                });
                                            }
                                            : null,
                                        onChangeEnd: maxMs > 0
                                            ? (value) {
                                                final target = Duration(
                                                    milliseconds:
                                                        value.round(),
                                                );

                                                setState(() {
                                                    dragPosition = null;
                                                });

                                                widget.player.seek(target);
                                            }
                                            : null,
                                    ),
                                ),

                                Padding(
                                    padding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 7,
                                        ),
                                    child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                            Text(
                                                formatDuration(position),
                                                style: TextStyle(
                                                    color: muted,
                                                    fontSize: 12,
                                                    fontWeight:
                                                        FontWeight.w500,
                                                ),
                                            ),
                                            Text(
                                                formatDuration(duration),
                                                style: TextStyle(
                                                    color: muted,
                                                    fontSize: 12,
                                                    fontWeight:
                                                        FontWeight.w500,
                                                ),
                                            ),
                                        ],
                                    ),
                                ),
                            ],
                        );
                    },
                );
            },
        );
    }

    // ==================== ARTWORK UI ====================

    Widget buildArtwork(double size, SongModel song) {
        final bytes =
            artworkSongId == song.id ? artwork : null;

        return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                    BoxShadow(
                        color: accent.withValues(alpha: 0.14),
                        blurRadius: 46,
                        spreadRadius: 1,
                        offset: const Offset(0, 18),
                    ),
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.20),
                        blurRadius: 26,
                        offset: const Offset(0, 12),
                    ),
                ],
            ),
            child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: bytes != null
                        ? Image.memory(
                            bytes,
                            key: ValueKey(song.id),
                            width: size,
                            height: size,
                            fit: BoxFit.cover,
                            gaplessPlayback: false,
                        )
                        : Container(
                            key: ValueKey('empty-${song.id}'),
                            width: size,
                            height: size,
                            decoration: BoxDecoration(
                                gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                        Color.alphaBlend(
                                            accent.withValues(
                                                alpha: 0.27,
                                            ),
                                            background,
                                        ),
                                        surface,
                                        background,
                                    ],
                                ),
                            ),
                            child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                    Icon(
                                        Icons.album_rounded,
                                        size: size * 0.29,
                                        color: accent,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                        'WILD MUSIC',
                                        style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 3,
                                            color: foreground,
                                        ),
                                    ),
                                ],
                            ),
                        ),
                ),
            ),
        );
    }

    // ==================== SONG INFORMATION ====================

    Widget buildSongInformation(SongModel song) {
        return Column(
            children: [
                Text(
                    songTitle(song),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: foreground,
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                        height: 1.2,
                    ),
                ),

                const SizedBox(height: 10),

                Text(
                    songArtist(song),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: muted,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                    ),
                ),
            ],
        );
    }

    // ==================== HEADER ====================

    Widget buildHeader(BuildContext context) {
        return Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 20, 8),
            child: Row(
                children: [
                    IconButton(
                        tooltip: 'Свернуть плеер',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: foreground,
                            size: 32,
                        ),
                    ),

                    Expanded(
                        child: Column(
                            children: [
                                Text(
                                    'СЕЙЧАС ИГРАЕТ',
                                    style: TextStyle(
                                        color: muted,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 2.2,
                                    ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                    'WILD MUSIC',
                                    style: TextStyle(
                                        color: foreground,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1,
                                    ),
                                ),
                            ],
                        ),
                    ),

                    SizedBox(
                        width: 48,
                        child: Icon(
                            Icons.graphic_eq_rounded,
                            color: accent,
                            size: 25,
                        ),
                    ),
                ],
            ),
        );
    }

    // ==================== EMPTY STATE ====================

    Widget buildEmptyState() {
        return Scaffold(
            backgroundColor: background,
            appBar: AppBar(
                backgroundColor: background,
                foregroundColor: foreground,
                elevation: 0,
            ),
            body: Center(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                        Icon(
                            Icons.music_off_rounded,
                            color: accent,
                            size: 60,
                        ),

                        const SizedBox(height: 16),

                        Text(
                            'Трек не выбран',
                            style: TextStyle(
                                color: foreground,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                            ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                            'Выбери музыку из библиотеки',
                            style: TextStyle(
                                color: muted,
                                fontSize: 13,
                            ),
                        ),
                    ],
                ),
            ),
        );
    }

    // ==================== MAIN SCREEN ====================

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
                    return buildEmptyState();
                }

                final song = widget.songs[index];

                if (artworkSongId != song.id) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && artworkSongId != song.id) {
                            loadArtwork(song);
                        }
                    });
                }

                return Scaffold(
                    backgroundColor: background,
                    body: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 550),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) {
                        return Opacity(
                            opacity: value,
                            child: Transform.translate(
                                offset: Offset(0, 18 * (1 - value)),
                                child: child,
                            ),
                        );
                    },
                    child:SafeArea(
                        child: Column(
                                children: [
                                    buildHeader(context),

                                    Expanded(
                                        child: LayoutBuilder(
                                            builder: (context, constraints) {
                                                final artworkSize = math.min(
                                                    constraints.maxWidth - 56,
                                                    math.min(
                                                        constraints.maxHeight *
                                                            0.43,
                                                        380.0,
                                                    ),
                                                ).clamp(160.0, 380.0);

                                                return SingleChildScrollView(
                                                    physics:
                                                        const BouncingScrollPhysics(),
                                                    child: ConstrainedBox(
                                                        constraints: BoxConstraints(
                                                            minHeight: constraints
                                                                .maxHeight,
                                                        ),
                                                        child: Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .fromLTRB(
                                                                        24,
                                                                        20,
                                                                        24,
                                                                        30,
                                                                    ),
                                                            child: Column(
                                                                mainAxisAlignment:
                                                                    MainAxisAlignment
                                                                        .spaceEvenly,
                                                                children: [
                                                                    const SizedBox(
                                                                        height: 10,
                                                                    ),

                                                                    Center(
                                                                        child:
                                                                            buildArtwork(
                                                                                artworkSize,
                                                                                song,
                                                                            ),
                                                                    ),

                                                                    const SizedBox(
                                                                        height: 34,
                                                                    ),

                                                                    buildSongInformation(
                                                                        song,
                                                                    ),

                                                                    const SizedBox(
                                                                        height: 34,
                                                                    ),

                                                                    buildProgress(
                                                                        song,
                                                                    ),

                                                                    const SizedBox(
                                                                        height: 20,
                                                                    ),

                                                                    buildControls(),

                                                                    const SizedBox(
                                                                        height: 28,
                                                                    ),

                                                                    Container(
                                                                        padding:
                                                                            const EdgeInsets
                                                                                .symmetric(
                                                                                    horizontal:
                                                                                        14,
                                                                                    vertical:
                                                                                        10,
                                                                                ),
                                                                        decoration:
                                                                            BoxDecoration(
                                                                                color:
                                                                                    surface,
                                                                                borderRadius:
                                                                                    BorderRadius.circular(
                                                                                        30,
                                                                                    ),
                                                                            ),
                                                                        child: Row(
                                                                            mainAxisSize:
                                                                                MainAxisSize.min,
                                                                            children: [
                                                                                Icon(
                                                                                    Icons
                                                                                        .headphones_rounded,
                                                                                    color:
                                                                                        accent,
                                                                                    size:
                                                                                        17,
                                                                                ),
                                                                                const SizedBox(
                                                                                    width:
                                                                                        8,
                                                                                ),
                                                                                Text(
                                                                                    'Твоя музыка. Твои правила.',
                                                                                    style:
                                                                                        TextStyle(
                                                                                            color:
                                                                                                muted,
                                                                                            fontSize:
                                                                                                11,
                                                                                            fontWeight:
                                                                                                FontWeight.w500,
                                                                                        ),
                                                                                ),
                                                                            ],
                                                                        ),
                                                                    ),
                                                                ],
                                                            ),
                                                        ),
                                                    ),
                                                );
                                            },
                                        ),
                                    ),
                                ],
                            ),
                        ),
                    )
                );
            },
        );
    }
}
