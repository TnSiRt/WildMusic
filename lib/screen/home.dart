import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:wild_music/model/playlist.dart';
import 'package:wild_music/playlist_storage.dart';
import 'package:wild_music/screen/player_snippet.dart';
import 'package:wild_music/screen/playlist.dart';
import 'package:wild_music/screen/playlist_snippet.dart';
import 'package:wild_music/screen/settings.dart';
import 'package:wild_music/theme.dart';
import 'package:wild_music/widget/song_artwork.dart';

class HomeScreen extends StatefulWidget {
    const HomeScreen({
        super.key,
        required this.player,
        required this.onThemeChanged,
    });

    final AudioPlayer player;
    final VoidCallback onThemeChanged;

    @override
    State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
    final DeviceAudioQuery audioQuery = DeviceAudioQuery();
    final PlaylistStorage playlistStorage = PlaylistStorage();
    final List<MusicPlaylist> playlists = [];

    List<SongModel> songs = [];
    List<SongModel> activeQueue = [];
    bool isLoading = true;
    bool hasStarted = false;
    int? currentIndex;
    late final StreamSubscription<int?> indexSubscription;

    @override
    void initState() {
        super.initState();
        currentIndex = widget.player.currentIndex;
        indexSubscription = widget.player.currentIndexStream.listen((index) {
            if (mounted) setState(() => currentIndex = index);
        });
        loadPlaylists();
        loadSongs();
    }

    Future<void> loadPlaylists() async {
        try {
            final loaded = await playlistStorage.load();
            if (!mounted) return;
            setState(() {
                playlists
                    ..clear()
                    ..addAll(loaded);
            });
        } catch (error) {
            debugPrint('Playlist load error: $error');
        }
    }

    Future<void> savePlaylists() async {
        try {
            await playlistStorage.save(playlists);
            if (mounted) setState(() {});
        } catch (error) {
            debugPrint('Playlist save error: $error');
            if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Не удалось сохранить плейлисты')),
                );
            }
        }
    }

    Future<void> createPlaylist() async {
        final controller = TextEditingController();
        final name = await showDialog<String>(
            context: context,
            builder: (context) => AlertDialog(
                title: const Text('Новый плейлист'),
                content: TextField(
                    controller: controller,
                    autofocus: true,
                    maxLength: 60,
                    decoration: const InputDecoration(hintText: 'Название'),
                    onSubmitted: (value) => Navigator.pop(context, value.trim()),
                ),
                actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Отмена'),
                    ),
                    TextButton(
                        onPressed: () => Navigator.pop(context, controller.text.trim()),
                        child: const Text('Создать'),
                    ),
                ],
            ),
        );
        // Диалог завершён, контроллер больше не используется.
        if (!mounted || name == null || name.isEmpty) return;
        setState(() {
            playlists.add(MusicPlaylist(
                id: DateTime.now().microsecondsSinceEpoch.toString(),
                name: name,
                songIds: [],
            ));
        });
        await savePlaylists();
    }

    Future<void> loadSongs() async {
        if (mounted) setState(() => isLoading = true);
        try {
            var status = await audioQuery.checkPermission();
            if (status != PermissionStatus.granted) {
                status = await audioQuery.requestPermission();
            }
            if (status != PermissionStatus.granted) return;

            final result = await audioQuery.querySongs(sortType: SongSortType.title);
            final valid = result.where((s) => s.data != null && s.data!.isNotEmpty).toList();
            if (!mounted) return;
            setState(() => songs = valid);

            // Не сбрасываем очередь и текущую песню при повторном сканировании.
            if (!hasStarted) {
                activeQueue = valid;
                if (valid.isNotEmpty) {
                    await widget.player.setAudioSources(buildSources(valid), initialIndex: 0);
                } else {
                    await widget.player.clearAudioSources();
                }
            }
            debugPrint('Найдено треков: ${valid.length}');
        } catch (error) {
            debugPrint('Ошибка загрузки музыки: $error');
        } finally {
            if (mounted) setState(() => isLoading = false);
        }
    }

    List<AudioSource> buildSources(List<SongModel> queue) {
        return queue.map((song) => AudioSource.uri(
            Uri.file(song.data!),
            tag: MediaItem(
                id: song.id.toString(),
                title: song.title,
                artist: song.artist ?? 'Unknown Artist',
                duration: song.duration == null
                    ? null
                    : Duration(milliseconds: song.duration!),
            ),
        )).toList();
    }

    Future<void> playQueue(List<SongModel> queue, int index, [bool shuffle = false]) async {
        if (queue.isEmpty || index < 0 || index >= queue.length) return;
        try {
            // Снимок очереди: изменение плейлиста не сломает текущую сессию.
            final snapshot = List<SongModel>.of(queue);
            await widget.player.setAudioSources(
                buildSources(snapshot),
                initialIndex: index,
                initialPosition: Duration.zero,
            );
            if (shuffle) {
                await widget.player.setShuffleModeEnabled(true);
                await widget.player.shuffle();
            }
            if (!mounted) return;
            setState(() {
                activeQueue = snapshot;
                currentIndex = index;
                hasStarted = true;
            });
            unawaited(widget.player.play());
        } catch (error) {
            debugPrint('Ошибка воспроизведения: $error');
        }
    }

    void openPlaylist(MusicPlaylist playlist) {
        Navigator.of(context).push(MaterialPageRoute(
            builder: (context) => PlaylistScreen(
                playlist: playlist,
                songs: songs,
                onChanged: (_) => savePlaylists(),
                onPlay: (queue, index, shuffle) => playQueue(queue, index, shuffle),
            ),
        ));
    }

    List<String> parseTitle(String title) {
        final pos = title.indexOf(' - ');
        if (pos < 0) return [];
        return [title.substring(0, pos).trim(), title.substring(pos + 3).trim()];
    }

    @override
    void dispose() {
        indexSubscription.cancel();
        super.dispose();
    }

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            appBar: AppBar(
                title: Text('Wild Music', style: TextStyle(color: primaryColor)),
                backgroundColor: secondColor,
                actions: [
                    IconButton(
                        icon: Icon(Icons.settings, color: primaryColor),
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (context) => SettingsScreen(
                                onThemeChanged: widget.onThemeChanged,
                            ),
                        )),
                    ),
                ],
            ),
            backgroundColor: primaryColor,
            body: Column(
                children: [
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                            Text('Плейлисты', style: TextStyle(color: secondColor, fontSize: 30)),
                            IconButton(
                                icon: Icon(Icons.add, color: secondColor),
                                onPressed: createPlaylist,
                            ),
                        ],
                    ),
                    const Divider(),
                    SizedBox(
                        height: 150,
                        child: playlists.isEmpty
                            ? Center(child: Text('У вас пока нет плейлистов', style: TextStyle(color: secondColor)))
                            : ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: playlists.length,
                                separatorBuilder: (context, index) => const SizedBox(width: 6),
                                itemBuilder: (context, index) {
                                    final playlist = playlists[index];
                                    return PlayListCard(
                                        key: ValueKey(playlist.id),
                                        playlist: playlist,
                                        songs: songs,
                                        onOpen: () => openPlaylist(playlist),
                                        onPlay: () {
                                            final lookup = {for (final s in songs) s.id: s};
                                            final queue = playlist.songIds.map((id) => lookup[id])
                                                .whereType<SongModel>().toList();
                                            playQueue(queue, 0);
                                        },
                                    );
                                },
                            ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                            Text('Вся музыка', style: TextStyle(color: secondColor, fontSize: 30)),
                            IconButton(
                                icon: Icon(Icons.sync, color: secondColor),
                                onPressed: loadSongs,
                            ),
                        ],
                    ),
                    const Divider(),
                    Expanded(
                        child: isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : songs.isEmpty
                                ? Center(child: Text('Музыка не найдена', style: TextStyle(color: secondColor)))
                                : ListView.separated(
                                    itemCount: songs.length,
                                    separatorBuilder: (context, index) => const Divider(),
                                    itemBuilder: (context, index) {
                                        final song = songs[index];
                                        final data = parseTitle(song.title);
                                        return ListTile(
                                            leading: SongArtwork(key: ValueKey(song.id), song: song),
                                            title: Text(
                                                data.isEmpty ? song.title : data[1],
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(color: secondColor),
                                            ),
                                            subtitle: Text(
                                                data.isEmpty ? (song.artist ?? 'Unknown Artist') : data[0],
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(color: secondColor.withValues(alpha: 0.6)),
                                            ),
                                            onTap: () => playQueue(songs, index),
                                        );
                                    },
                                ),
                    ),
                    if (hasStarted && activeQueue.isNotEmpty)
                        Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            child: BannerPlayer(player: widget.player, songs: activeQueue),
                        ),
                    const SizedBox(height: 10),
                ],
            ),
        );
    }
}
