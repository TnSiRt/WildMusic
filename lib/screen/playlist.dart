import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:wild_music/model/playlist.dart';
import 'package:wild_music/screen/song_piuker.dart';
import 'package:wild_music/theme.dart';
import 'package:wild_music/widget/song_artwork.dart';

class PlaylistScreen extends StatefulWidget {
    const PlaylistScreen({
        super.key,
        required this.playlist,
        required this.songs,
        required this.onChanged,
        required this.onPlay,
    });

    final MusicPlaylist playlist;
    final List<SongModel> songs;
    final ValueChanged<MusicPlaylist> onChanged;
    final Future<void> Function(List<SongModel>, int, bool) onPlay;

    @override
    State<PlaylistScreen> createState() => PlaylistScreenState();
}

class PlaylistScreenState extends State<PlaylistScreen> {
    List<SongModel> get tracks {
        final lookup = {for (final song in widget.songs) song.id: song};
        return widget.playlist.songIds.map((id) => lookup[id])
            .whereType<SongModel>().toList();
    }

    Future<void> addSongs() async {
        final selectedIds = await Navigator.push<List<int>>(
            context,
            MaterialPageRoute(
                builder: (context) => SongPickerScreen(
                    songs: widget.songs,
                    selectedIds: widget.playlist.songIds,
                ),
            ),
        );
        if (!mounted || selectedIds == null) return;
        setState(() {
            widget.playlist.songIds = selectedIds;
        });
        widget.onChanged(widget.playlist);
    }

    Future<void> play(int index, {bool shuffle = false}) async {
        final selected = tracks;
        if (selected.isEmpty) return;
        await widget.onPlay(selected, index, shuffle);
    }

    Widget buildCover(List<SongModel> selected) {
        return ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
                width: 190,
                height: 190,
                child: GridView.builder(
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
                                color: secondColor.withValues(alpha: 0.75),
                                child: Icon(Icons.music_note, color: primaryColor, size: 38),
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
            ),
        );
    }

    @override
    Widget build(BuildContext context) {
        final selected = tracks;
        return Scaffold(
            backgroundColor: primaryColor,
            appBar: AppBar(
                backgroundColor: secondColor,
                foregroundColor: primaryColor,
                centerTitle: true,
                title: Text(widget.playlist.name),
            ),
            body: Column(
                children: [
                    Padding(
                        padding: const EdgeInsets.all(16),
                        child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                                color: secondColor.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: secondColor.withValues(alpha: 0.18)),
                            ),
                            child: Column(
                                children: [
                                    buildCover(selected),
                                    const SizedBox(height: 18),
                                    Text(
                                        widget.playlist.name,
                                        style: TextStyle(
                                            color: secondColor,
                                            fontSize: 27,
                                            fontWeight: FontWeight.bold,
                                        ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                        '${selected.length} композиций',
                                        style: TextStyle(color: secondColor.withValues(alpha: 0.60)),
                                    ),
                                    const SizedBox(height: 20),
                                    Row(
                                        children: [
                                            Expanded(
                                                child: ElevatedButton.icon(
                                                    onPressed: selected.isEmpty ? null : () => play(0),
                                                    icon: const Icon(Icons.play_arrow, size: 28),
                                                    label: const Text('Слушать'),
                                                    style: ElevatedButton.styleFrom(
                                                        backgroundColor: secondColor,
                                                        foregroundColor: primaryColor,
                                                        minimumSize: const Size(0, 52),
                                                    ),
                                                ),
                                            ),
                                            const SizedBox(width: 10),
                                            IconButton.filled(
                                                onPressed: selected.isEmpty ? null : () => play(0, shuffle: true),
                                                style: IconButton.styleFrom(
                                                    backgroundColor: secondColor.withValues(alpha: 0.15),
                                                    foregroundColor: secondColor,
                                                    minimumSize: const Size(52, 52),
                                                ),
                                                icon: const Icon(Icons.shuffle),
                                            ),
                                        ],
                                    ),
                                ],
                            ),
                        ),
                    ),
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                                Text(
                                    'Композиции',
                                    style: TextStyle(
                                        color: secondColor,
                                        fontSize: 23,
                                        fontWeight: FontWeight.bold,
                                    ),
                                ),
                                IconButton(
                                    onPressed: addSongs,
                                    icon: Icon(Icons.add, color: secondColor),
                                ),
                            ],
                        ),
                    ),
                    Divider(color: secondColor.withValues(alpha: 0.35), height: 1),
                    Expanded(
                        child: selected.isEmpty
                            ? Center(
                                child: Text('Добавь треки кнопкой +', style: TextStyle(color: secondColor)),
                            )
                            : ListView.separated(
                                itemCount: selected.length,
                                separatorBuilder: (context, index) => Divider(
                                    height: 1,
                                    color: secondColor.withValues(alpha: 0.2),
                                ),
                                itemBuilder: (context, index) {
                                    final song = selected[index];
                                    return ListTile(
                                        leading: SongArtwork(key: ValueKey(song.id), song: song),
                                        title: Text(
                                            song.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(color: secondColor),
                                        ),
                                        subtitle: Text(
                                            song.artist ?? 'Unknown Artist',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(color: secondColor.withValues(alpha: 0.6)),
                                        ),
                                        trailing: IconButton(
                                            onPressed: () {
                                                setState(() {
                                                    widget.playlist.songIds.remove(song.id);
                                                });
                                                widget.onChanged(widget.playlist);
                                            },
                                            icon: Icon(Icons.remove_circle_outline, color: secondColor),
                                        ),
                                        onTap: () => play(index),
                                    );
                                },
                            ),
                    ),
                ],
            ),
        );
    }
}
