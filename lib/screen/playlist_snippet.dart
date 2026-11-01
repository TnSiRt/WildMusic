import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:wild_music/model/playlist.dart';
import 'package:wild_music/theme.dart';
import 'package:wild_music/widget/song_artwork.dart';

class PlayListCard extends StatelessWidget {
    const PlayListCard({
        super.key,
        required this.playlist,
        required this.songs,
        required this.onOpen,
        required this.onPlay,
    });

    final MusicPlaylist playlist;
    final List<SongModel> songs;
    final VoidCallback onOpen;
    final VoidCallback onPlay;

    @override
    Widget build(BuildContext context) {
        final lookup = {for (final song in songs) song.id: song};
        final selected = playlist.songIds.map((id) => lookup[id])
            .whereType<SongModel>().take(4).toList();

        return SizedBox(
            width: 150,
            height: 150,
            child: Card(
                clipBehavior: Clip.antiAlias,
                color: secondColor,
                child: InkWell(
                    onTap: onOpen,
                    child: Stack(
                        fit: StackFit.expand,
                        children: [
                            GridView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                padding: EdgeInsets.zero,
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    mainAxisSpacing: 2,
                                    crossAxisSpacing: 2,
                                ),
                                itemCount: 4,
                                itemBuilder: (context, index) {
                                    if (index >= selected.length) {
                                        return ColoredBox(
                                            color: secondColor.withValues(alpha: 0.85),
                                            child: Icon(Icons.music_note, color: primaryColor),
                                        );
                                    }
                                    return LayoutBuilder(
                                        builder: (context, constraints) => SongArtwork(
                                            key: ValueKey(selected[index].id),
                                            song: selected[index],
                                            size: constraints.maxWidth,
                                            radius: 0,
                                        ),
                                    );
                                },
                            ),
                            Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: Container(
                                    padding: const EdgeInsets.fromLTRB(6, 12, 44, 6),
                                    decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [Colors.transparent, Colors.black87],
                                        ),
                                    ),
                                    child: Text(
                                        playlist.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Colors.white),
                                    ),
                                ),
                            ),
                            Positioned(
                                right: 3,
                                bottom: 3,
                                child: IconButton.filled(
                                    onPressed: playlist.songIds.isEmpty ? null : onPlay,
                                    style: IconButton.styleFrom(
                                        backgroundColor: primaryColor,
                                        foregroundColor: secondColor,
                                    ),
                                    icon: const Icon(Icons.play_arrow_rounded),
                                ),
                            ),
                        ],
                    ),
                ),
            ),
        );
    }
}
