import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:wild_music/model/playlist.dart';
import 'package:wild_music/storage/theme.dart';
import 'package:wild_music/widget/song_artwork.dart';

class PlayListCard extends StatelessWidget {
    const PlayListCard({
        super.key,
        required this.playlist,
        required this.songs,
        required this.onOpen,
        required this.onPlay,
        required this.onGlobalLoadList,
    });

    final MusicPlaylist playlist;
    final List<SongModel> songs;
    final VoidCallback onOpen;
    final VoidCallback onPlay;
    final VoidCallback onGlobalLoadList;

    Color get accent => secondColor;

    Color get accentForeground =>
        ThemeData.estimateBrightnessForColor(accent) ==
                Brightness.dark
            ? Colors.white
            : Colors.black;

    Widget buildArtworkTile(
        SongModel? song,
        double size,
        int index,
    ) {
        if (song == null) {
            return ColoredBox(
                color: Color.alphaBlend(
                    accent.withValues(alpha: 0.14),
                    primaryColor,
                ),
                child: Center(
                    child: Icon(
                        Icons.music_note_rounded,
                        color: accent.withValues(alpha: 0.6),
                        size: 27,
                    ),
                ),
            );
        }

        return SongArtwork(
            key: ValueKey(song.id),
            song: song,
            size: size,
            radius: 0,
        );
    }

    Widget buildArtworkGrid(List<SongModel> selected) {
        return LayoutBuilder(
            builder: (context, constraints) {
                const gap = 3.0;

                final tileWidth =
                    (constraints.maxWidth - gap) / 2;
                final tileHeight =
                    (constraints.maxHeight - gap) / 2;

                // SongArtwork имеет квадратную форму.
                final tileSize = tileWidth < tileHeight
                    ? tileWidth
                    : tileHeight;

                SongModel? songAt(int index) {
                    return index < selected.length
                        ? selected[index]
                        : null;
                }

                return RepaintBoundary(
                    child: ClipRRect(
                        borderRadius: BorderRadius.circular(19),
                        child: Column(
                            children: [
                                Row(
                                    children: [
                                        Expanded(
                                            child: SizedBox(
                                                height: tileHeight,
                                                child: FittedBox(
                                                    fit: BoxFit.cover,
                                                    child: buildArtworkTile(
                                                        songAt(0),
                                                        tileSize,
                                                        0,
                                                    ),
                                                ),
                                            ),
                                        ),
                                        const SizedBox(width: gap),
                                        Expanded(
                                            child: SizedBox(
                                                height: tileHeight,
                                                child: FittedBox(
                                                    fit: BoxFit.cover,
                                                    child: buildArtworkTile(
                                                        songAt(1),
                                                        tileSize,
                                                        1,
                                                    ),
                                                ),
                                            ),
                                        ),
                                    ],
                                ),
                                const SizedBox(height: gap),
                                Row(
                                    children: [
                                        Expanded(
                                            child: SizedBox(
                                                height: tileHeight,
                                                child: FittedBox(
                                                    fit: BoxFit.cover,
                                                    child: buildArtworkTile(
                                                        songAt(2),
                                                        tileSize,
                                                        2,
                                                    ),
                                                ),
                                            ),
                                        ),
                                        const SizedBox(width: gap),
                                        Expanded(
                                            child: SizedBox(
                                                height: tileHeight,
                                                child: FittedBox(
                                                    fit: BoxFit.cover,
                                                    child: buildArtworkTile(
                                                        songAt(3),
                                                        tileSize,
                                                        3,
                                                    ),
                                                ),
                                            ),
                                        ),
                                    ],
                                ),
                            ],
                        ),
                    ),
                );
            },
        );
    }

    @override
    Widget build(BuildContext context) {
        final lookup = {
            for (final song in songs) song.id: song,
        };

        final selected = playlist.songIds
            .map((id) => lookup[id])
            .whereType<SongModel>()
            .take(4)
            .toList();

        final trackCount = playlist.songIds.length;

        return SizedBox(
            width: 160,
            height: 160,
            child: Material(
                color: primaryColor,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                    onTap: onOpen,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                        decoration: BoxDecoration(
                            color: const Color(0xFF242424),
                            borderRadius: BorderRadius.circular(20),
                        ),
                        child: Stack(
                            fit: StackFit.expand,
                            children: [
                                // ===== ARTWORK GRID =====
                                buildArtworkGrid(selected),

                                // ===== TRACK COUNT =====
                                Positioned(
                                    left: 10,
                                    bottom: 10,
                                    child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                            color: Colors.black,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                                color: Colors.white24,
                                            ),
                                        ),
                                        child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                                const Icon(
                                                    Icons.music_note_rounded,
                                                    color: Colors.white,
                                                    size: 12,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                    '$trackCount',
                                                    style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                    ),
                                                ),
                                            ],
                                        ),
                                    ),
                                ),


                                // ===== PLAY BUTTON =====
                                Positioned(
                                    right: 9,
                                    bottom: 10,
                                    child: Material(
                                        color: trackCount > 0
                                            ? accent
                                            : Colors.white24,
                                        borderRadius:
                                            BorderRadius.circular(14),
                                        child: InkWell(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            onTap: trackCount > 0
                                                ? onPlay
                                                : null,
                                            child: SizedBox(
                                                width: 40,
                                                height: 40,
                                                child: Icon(
                                                    Icons.play_arrow_rounded,
                                                    color: trackCount > 0
                                                        ? accentForeground
                                                        : Colors.white54,
                                                    size: 27,
                                                ),
                                            ),
                                        ),
                                    ),
                                ),
                            ],
                        ),
                    ),
                ),
            ),
        );
    }
}
