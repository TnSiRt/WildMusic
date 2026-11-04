import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'package:wild_music/model/playlist.dart';
import 'package:wild_music/storage/artwork_storage.dart';
import 'package:wild_music/storage/playlist_storage.dart';
import 'package:wild_music/widget/player_snippet.dart';
import 'package:wild_music/screen/playlist.dart';
import 'package:wild_music/widget/playlist_snippet.dart';
import 'package:wild_music/screen/settings.dart';
import 'package:wild_music/storage/theme.dart';
import 'package:wild_music/widget/song_artwork.dart';
import 'package:flutter/services.dart';
import 'package:wild_music/storage/media_service.dart';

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

    final TextEditingController searchController = TextEditingController();

    List<SongModel> songs = [];
    List<SongModel> activeQueue = [];

    bool isLoading = true;
    bool hasStarted = false;
    bool searchVisible = false;
    bool deletingSong = false;

    String searchQuery = '';
    int? currentIndex;

    late final StreamSubscription<int?> indexSubscription;

    // ==================== COLORS ====================

    Color get background => primaryColor;
    Color get accent => secondColor;

    Color get foreground =>
        ThemeData.estimateBrightnessForColor(background) ==
                Brightness.dark
            ? Colors.white
            : const Color(0xFF17171D);

    Color get muted =>
        foreground.withValues(alpha: 0.55);

    Color get surface => Color.alphaBlend(
        foreground.withValues(alpha: 0.055),
        background,
    );

    Color get elevatedSurface => Color.alphaBlend(
        foreground.withValues(alpha: 0.09),
        background,
    );

    Color get borderColor =>
        foreground.withValues(alpha: 0.10);

    Color get accentForeground =>
        ThemeData.estimateBrightnessForColor(accent) ==
                Brightness.dark
            ? Colors.white
            : Colors.black;

    // ==================== LIFECYCLE ====================

    @override
    void initState() {
        super.initState();

        currentIndex = widget.player.currentIndex;

        indexSubscription = widget.player.currentIndexStream.listen((index) {
            if (!mounted || index == null) return;

            setState(() {
                currentIndex = index;
            });

            if (index >= 0 && index < activeQueue.length) {
                unawaited(preloadArtwork(activeQueue[index]));
            }
        });

        searchController.addListener(() {
            if (!mounted) return;

            setState(() {
                searchQuery =
                    searchController.text.trim().toLowerCase();
            });
        });

        loadPlaylists();
        loadSongs();
    }

    @override
    void dispose() {
        indexSubscription.cancel();
        searchController.dispose();
        super.dispose();
    }

    // ==================== STORAGE ====================

    Future<void> deleteSong(SongModel song) async {
        if (deletingSong) return;

        final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
                title: const Text('Удалить трек?'),
                content: Text(
                    '«${song.title}» будет навсегда удалён с устройства.',
                ),
                actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Отмена'),
                    ),
                    TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text(
                            'Удалить',
                            style: TextStyle(color: Colors.redAccent),
                        ),
                    ),
                ],
            ),
        );

        if (confirmed != true || !mounted) return;

        deletingSong = true;

        try {
            final deleted = await MediaService.deleteSong(song.id);

            if (!mounted || !deleted) return;

            // Убираем удалённый файл из очереди just_audio.
            for (var i = activeQueue.length - 1; i >= 0; i--) {
                if (activeQueue[i].id == song.id) {
                    await widget.player.removeAudioSourceAt(i);
                    activeQueue.removeAt(i);
                }
            }

            // Убираем из сохранённых плейлистов.
            for (final playlist in playlists) {
                playlist.songIds.removeWhere((id) => id == song.id);
            }

            await savePlaylists();

            if (!mounted) return;

            setState(() {
                songs.removeWhere((item) => item.id == song.id);
                currentIndex = widget.player.currentIndex;
                hasStarted = activeQueue.isNotEmpty;
            });

            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Трек удалён с устройства'),
                ),
            );
        } on PlatformException catch (error) {
            if (!mounted) return;

            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text('Ошибка удаления: ${error.message}'),
                ),
            );
        } catch (error) {
            if (!mounted) return;

            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Ошибка: $error')),
            );
        } finally {
            deletingSong = false;
        }
    }

    Future<void> preloadArtwork(SongModel song) async {
        final bytes = await ArtworkCache.get(song.id);

        if (!mounted || bytes == null) return;

        await precacheImage(
            ResizeImage(
                MemoryImage(bytes),
                width: 500,
                height: 500,
            ),
            context,
        );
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
                showMessage('Не удалось сохранить плейлисты');
            }
        }
    }

    void showMessage(String message) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(message),
                behavior: SnackBarBehavior.floating,
                backgroundColor: elevatedSurface,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                ),
                duration: const Duration(seconds: 3),
            ),
        );
    }

    void UpdateListAndState() {
        loadPlaylists();
        setState(() {});
    }

    // ==================== PLAYLISTS ====================

    Future<void> addSongToPlaylist(SongModel song) async {
        if (playlists.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Сначала создай плейлист'),
                ),
            );
            return;
        }

        final selected = await showModalBottomSheet<MusicPlaylist>(
            context: context,
            backgroundColor: primaryColor,
            builder: (context) {
                return SafeArea(
                    child: ListView(
                        shrinkWrap: true,
                        children: [
                            Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                    'Добавить в плейлист',
                                    style: TextStyle(
                                        color: secondColor,
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                    ),
                                ),
                            ),
                            ...playlists.map((playlist) {
                                return ListTile(
                                    leading: Icon(
                                        Icons.queue_music_rounded,
                                        color: secondColor,
                                    ),
                                    title: Text(
                                        playlist.name,
                                        style: TextStyle(
                                            color: secondColor,
                                        ),
                                    ),
                                    onTap: () {
                                        Navigator.pop(context, playlist);
                                    },
                                );
                            }),
                        ],
                    ),
                );
            },
        );

        if (!mounted || selected == null) return;

        if (selected.songIds.contains(song.id)) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Трек уже есть в плейлисте'),
                ),
            );
            return;
        }

        selected.songIds.add(song.id);
        await savePlaylists();

        if (!mounted) return;

        setState(() {});

        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(
                    'Добавлено в «${selected.name}»',
                ),
            ),
        );
    }

    Future<void> createPlaylist() async {
        final controller = TextEditingController();

        final name = await showDialog<String>(
            context: context,
            builder: (dialogContext) {
                return AlertDialog(
                    backgroundColor: elevatedSurface,
                    surfaceTintColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: BorderSide(color: borderColor),
                    ),
                    title: Row(
                        children: [
                            Icon(
                                Icons.library_music_rounded,
                                color: accent,
                            ),
                            const SizedBox(width: 12),
                            Text(
                                'Новый плейлист',
                                style: TextStyle(color: foreground),
                            ),
                        ],
                    ),
                    content: TextField(
                        controller: controller,
                        autofocus: true,
                        maxLength: 60,
                        textCapitalization:
                            TextCapitalization.sentences,
                        style: TextStyle(color: foreground),
                        cursorColor: accent,
                        decoration: InputDecoration(
                            hintText: 'Как назовём?',
                            hintStyle: TextStyle(color: muted),
                            filled: true,
                            fillColor: surface,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                    color: accent,
                                    width: 1.5,
                                ),
                            ),
                        ),
                        onSubmitted: (value) {
                            Navigator.pop(
                                dialogContext,
                                value.trim(),
                            );
                        },
                    ),
                    actionsPadding:
                        const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    actions: [
                        TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext),
                            child: Text(
                                'Отмена',
                                style: TextStyle(color: muted),
                            ),
                        ),
                        FilledButton(
                            onPressed: () => Navigator.pop(
                                dialogContext,
                                controller.text.trim(),
                            ),
                            style: FilledButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: accentForeground,
                            ),
                            child: const Text('Создать'),
                        ),
                    ],
                );
            },
        );

        if (!mounted || name == null || name.isEmpty) return;

        setState(() {
            playlists.add(
                MusicPlaylist(
                    id: DateTime.now()
                        .microsecondsSinceEpoch
                        .toString(),
                    name: name,
                    songIds: [],
                ),
            );
        });

        await savePlaylists();
    }

    Future<void> openPlaylist(MusicPlaylist playlist) async {
        final deleted = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
                builder: (context) => PlaylistScreen(
                    playlist: playlist,
                    songs: songs,
                    onChanged: (_) => savePlaylists(),
                    onPlay: (queue, index, shuffle) =>
                        playQueue(queue, index, shuffle),
                ),
            ),
        );

        if (!mounted || deleted != true) return;

        setState(() {
            playlists.removeWhere((item) => item.id == playlist.id);
        });

        await savePlaylists();
    }

    void playPlaylist(MusicPlaylist playlist) {
        final lookup = {
            for (final song in songs) song.id: song,
        };

        final queue = playlist.songIds
            .map((id) => lookup[id])
            .whereType<SongModel>()
            .toList();

        if (queue.isEmpty) {
            showMessage('В этом плейлисте пока нет музыки');
            return;
        }

        playQueue(queue, 0);
    }

    // ==================== AUDIO ====================

    Future<void> loadSongs() async {
        if (mounted) {
            setState(() => isLoading = true);
        }

        try {
            var status_edit_media = await MediaService.canManageMedia();
            var status = await audioQuery.checkPermission();

            if (status_edit_media == false) {
                await MediaService.requestManageMedia();
            }

            if (status != PermissionStatus.granted) {
                status = await audioQuery.requestPermission();
            }

            if (status != PermissionStatus.granted) {
                if (mounted) {
                    showMessage('Разреши доступ к музыке');
                }
                return;
            }

            final result = await audioQuery.querySongs(
                sortType: SongSortType.title,
            );

            final valid = result
                .where(
                    (song) =>
                        song.data != null &&
                        song.data!.isNotEmpty,
                )
                .toList();

            if (!mounted) return;

            setState(() => songs = valid);

            // При повторном сканировании не сбрасываем
            // уже запущенную очередь воспроизведения.
            if (!hasStarted) {
                activeQueue = valid;

                if (valid.isNotEmpty) {
                    await widget.player.setAudioSources(
                        buildSources(valid),
                        initialIndex: 0,
                    );
                } else {
                    await widget.player.clearAudioSources();
                }
            }

            debugPrint('Найдено треков: ${valid.length}');
            for (final song in songs) {
                debugPrint(
                    '[METADATA] '
                    'title="${song.title}" '
                    'artist="${song.artist}" '
                    'album="${song.album}" '
                    'path="${song.data}"',
                );
            }
        } catch (error) {
            debugPrint('Ошибка загрузки музыки: $error');

            if (mounted) {
                showMessage('Не удалось загрузить музыку');
            }
        } finally {
            if (mounted) {
                setState(() => isLoading = false);
            }
        }
    }

    List<AudioSource> buildSources(List<SongModel> queue) {
        return queue.map((song) {
            return AudioSource.uri(
                Uri.file(song.data!),
                tag: MediaItem(
                    id: song.id.toString(),
                    title: song.title,
                    artist: song.artist ?? 'Unknown Artist',
                    duration: song.duration == null
                        ? null
                        : Duration(
                            milliseconds: song.duration!,
                        ),
                ),
            );
        }).toList();
    }

    Future<void> playQueue(
        List<SongModel> queue,
        int index, [
        bool shuffle = false,
    ]) async {
        if (queue.isEmpty ||
            index < 0 ||
            index >= queue.length) {
            return;
        }

        try {
            final snapshot = List<SongModel>.of(queue);

            await widget.player.setShuffleModeEnabled(false);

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
                currentIndex = widget.player.currentIndex;
                hasStarted = true;
            });

            preloadArtwork(queue[index]);
            unawaited(widget.player.play());
        } catch (error) {
            debugPrint('Ошибка воспроизведения: $error');

            if (mounted) {
                showMessage('Не удалось воспроизвести трек');
            }
        }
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

        if (parsed.isNotEmpty) return parsed[0];

        return song.artist ?? 'Unknown Artist';
    }

    List<SongModel> get filteredSongs {
        if (searchQuery.isEmpty) return songs;

        return songs.where((song) {
            final title = songTitle(song).toLowerCase();
            final artist = songArtist(song).toLowerCase();

            return title.contains(searchQuery) ||
                artist.contains(searchQuery);
        }).toList();
    }

    SongModel? get currentSong {
        if (currentIndex == null ||
            currentIndex! < 0 ||
            currentIndex! >= activeQueue.length) {
            return null;
        }

        return activeQueue[currentIndex!];
    }

    // ==================== UI HELPERS ====================

    Widget sectionHeader({
        required String title,
        required IconData icon,
        Widget? action,
    }) {
        return Row(
            children: [
                Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                        icon,
                        color: accent,
                        size: 22,
                    ),
                ),

                const SizedBox(width: 13),

                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            Text(
                                title,
                                style: TextStyle(
                                    color: foreground,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                ),
                            ),
                        ],
                    ),
                ),

                if (action != null) action,
            ],
        );
    }

    Widget actionButton({
        required IconData icon,
        required VoidCallback onPressed,
        required String tooltip,
    }) {
        return Tooltip(
            message: tooltip,
            child: Material(
                color: surface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                    onTap: onPressed,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                        width: 43,
                        height: 43,
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: borderColor),
                        ),
                        child: Icon(
                            icon,
                            color: accent,
                            size: 23,
                        ),
                    ),
                ),
            ),
        );
    }

    Widget buildHeader() {
        return Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            decoration: BoxDecoration(
                color: background,
                border: Border(
                    bottom: BorderSide(color: borderColor),
                ),
            ),
            child: Row(
                children: [
                    Container(
                        width: 49,
                        height: 49,
                        decoration: BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                    accent,
                                    Color.alphaBlend(
                                        Colors.black.withValues(
                                            alpha: 0.24,
                                        ),
                                        accent,
                                    ),
                                ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                            Icons.graphic_eq_rounded,
                            color: accentForeground,
                            size: 29,
                        ),
                    ),

                    const SizedBox(width: 13),

                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                Text(
                                    'WILD MUSIC',
                                    style: TextStyle(
                                        color: foreground,
                                        fontSize: 21,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.3,
                                    ),
                                ),
                            ],
                        ),
                    ),

                    actionButton(
                        icon: Icons.settings_rounded,
                        tooltip: 'Настройки',
                        onPressed: () {
                            Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (context) =>
                                        SettingsScreen(
                                            onThemeChanged:
                                                widget.onThemeChanged,
                                        ),
                                ),
                            );
                        },
                    ),
                ],
            ),
        );
    }

    Widget buildPlaylists() {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                    ),
                    child: sectionHeader(
                        title: 'Плейлисты',
                        icon: Icons.queue_music_rounded,
                        action: actionButton(
                            icon: Icons.add_rounded,
                            tooltip: 'Новый плейлист',
                            onPressed: createPlaylist,
                        ),
                    ),
                ),

                const SizedBox(height: 17),

                if (playlists.isEmpty)
                    Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                        ),
                        child: Material(
                            color: surface,
                            borderRadius: BorderRadius.circular(20),
                            child: InkWell(
                                onTap: createPlaylist,
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 23,
                                    ),
                                    decoration: BoxDecoration(
                                        border: Border.all(
                                            color: borderColor,
                                        ),
                                        borderRadius:
                                            BorderRadius.circular(20),
                                    ),
                                    child: Column(
                                        children: [
                                            Icon(
                                                Icons.playlist_add_rounded,
                                                color: accent,
                                                size: 35,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                                'Создай свой первый плейлист',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                    color: foreground,
                                                    fontWeight:
                                                        FontWeight.w700,
                                                ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                                'Любимые треки — в одном месте',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                    color: muted,
                                                    fontSize: 12,
                                                ),
                                            ),
                                        ],
                                    ),
                                ),
                            ),
                        ),
                    )
                else
                    SizedBox(
                        height: 155,
                        child: ListView.separated(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                            ),
                            scrollDirection: Axis.horizontal,
                            itemCount: playlists.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                                final playlist = playlists[index];

                                return PlayListCard(
                                    key: ValueKey(playlist.id),
                                    playlist: playlist,
                                    songs: songs,
                                    onOpen: () => openPlaylist(playlist),
                                    onPlay: () =>
                                        playPlaylist(playlist),
                                    onGlobalLoadList:UpdateListAndState
                                );
                            },
                        ),
                    ),
            ],
        );
    }

    Widget buildSearchField() {
        return AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeInOut,
            child: searchVisible
                ? Padding(
                    padding: const EdgeInsets.only(top: 15),
                    child: TextField(
                        controller: searchController,
                        autofocus: true,
                        cursorColor: accent,
                        style: TextStyle(color: foreground),
                        decoration: InputDecoration(
                            hintText:
                                'Название трека или исполнитель...',
                            hintStyle: TextStyle(
                                color: muted,
                                fontSize: 13,
                            ),
                            prefixIcon: Icon(
                                Icons.search_rounded,
                                color: accent,
                            ),
                            suffixIcon: searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: Icon(
                                        Icons.close_rounded,
                                        color: muted,
                                    ),
                                    onPressed: searchController.clear,
                                )
                                : null,
                            filled: true,
                            fillColor: surface,
                            contentPadding:
                                const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                ),
                            border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(16),
                                borderSide: BorderSide(
                                    color: borderColor,
                                ),
                            ),
                            focusedBorder: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(16),
                                borderSide: BorderSide(
                                    color: accent,
                                    width: 1.5,
                                ),
                            ),
                        ),
                    ),
                )
                : const SizedBox(
                    width: double.infinity,
                    height: 0,
                ),
        );
    }

    Widget buildLibraryHeader() {
        return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
                children: [
                    sectionHeader(
                        title: 'Вся музыка',
                        icon: Icons.library_music_rounded,
                        action: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                                actionButton(
                                    icon: searchVisible
                                        ? Icons.close_rounded
                                        : Icons.search_rounded,
                                    tooltip: 'Поиск',
                                    onPressed: () {
                                        setState(() {
                                            searchVisible = !searchVisible;

                                            if (!searchVisible) {
                                                searchController.clear();
                                            }
                                        });
                                    },
                                ),

                                const SizedBox(width: 8),

                                actionButton(
                                    icon: Icons.refresh_rounded,
                                    tooltip: 'Обновить библиотеку',
                                    onPressed: loadSongs,
                                ),
                            ],
                        ),
                    ),

                    buildSearchField(),
                ],
            ),
        );
    }

    // ==================== SONG CARD ====================

    Widget buildSongTile(
        SongModel song,
        int index,
        bool playing,
    ) {
        final isCurrent = currentSong?.id == song.id;

        return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
                color: isCurrent
                    ? Color.alphaBlend(
                        accent.withValues(alpha: 0.11),
                        surface,
                    )
                    : surface,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                    onTap: () {
                        // Индекс в исходной библиотеке, не
                        // в отфильтрованном списке.
                        final originalIndex = songs.indexWhere(
                            (item) => item.id == song.id,
                        );

                        if (originalIndex >= 0) {
                            playQueue(songs, originalIndex);
                        }
                    },
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                        ),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                                color: isCurrent
                                    ? accent.withValues(alpha: 0.5)
                                    : borderColor,
                            ),
                        ),
                        child: Row(
                            children: [
                                ClipRRect(
                                    borderRadius:
                                        BorderRadius.circular(12),
                                    child: SizedBox(
                                        width: 54,
                                        height: 54,
                                        child: SongArtwork(
                                            key: ValueKey(song.id),
                                            song: song,
                                        ),
                                    ),
                                ),

                                const SizedBox(width: 13),

                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                            Text(
                                                songTitle(song),
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    color: isCurrent
                                                        ? accent
                                                        : foreground,
                                                    fontSize: 14,
                                                    fontWeight:
                                                        FontWeight.w700,
                                                ),
                                            ),

                                            const SizedBox(height: 5),

                                            Text(
                                                songArtist(song),
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    color: muted,
                                                    fontSize: 12,
                                                ),
                                            ),
                                        ],
                                    ),
                                ),

                                const SizedBox(width: 8),
                            
                                PopupMenuButton<String>(
                                    tooltip: 'Действия с треком',
                                    icon: Icon(
                                        Icons.more_vert_rounded,
                                        color: secondColor,
                                    ),
                                    color: surface,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                    ),
                                    onSelected: (value) {
                                        switch (value) {
                                            case 'playlist':
                                                addSongToPlaylist(song);
                                                break;

                                            case 'delete':
                                                deleteSong(song);
                                                break;
                                        }
                                    },
                                    itemBuilder: (context) => [
                                        PopupMenuItem(
                                            value: 'playlist',
                                            child: Row(
                                                children: [
                                                    Icon(
                                                        Icons.playlist_add_rounded,
                                                        color: foreground,
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Text(
                                                        'Добавить в плейлист',
                                                        style: TextStyle(color: foreground),
                                                    ),
                                                ],
                                            ),
                                        ),
                                        const PopupMenuItem(
                                            value: 'delete',
                                            child: Row(
                                                children: [
                                                    Icon(
                                                        Icons.delete_outline_rounded,
                                                        color: Colors.redAccent,
                                                    ),
                                                    SizedBox(width: 12),
                                                    Text(
                                                        'Удалить с устройства',
                                                        style: TextStyle(
                                                            color: Colors.redAccent,
                                                        ),
                                                    ),
                                                ],
                                            ),
                                        ),
                                    ],
                                )
                            ],
                        ),
                    ),
                ),
            ),
        );
    }

    Widget buildEmptyLibrary({
        required IconData icon,
        required String title,
        required String subtitle,
    }) {
        return Center(
            child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                        Container(
                            width: 74,
                            height: 74,
                            decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.11),
                                shape: BoxShape.circle,
                            ),
                            child: Icon(
                                icon,
                                color: accent,
                                size: 35,
                            ),
                        ),

                        const SizedBox(height: 18),

                        Text(
                            title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: foreground,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                            ),
                        ),

                        const SizedBox(height: 7),

                        Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: muted,
                                fontSize: 13,
                                height: 1.5,
                            ),
                        ),
                    ],
                ),
            ),
        );
    }

    Widget buildLibrary() {
        if (isLoading) {
            return Center(
                child: CircularProgressIndicator(
                    color: accent,
                    strokeWidth: 2.5,
                ),
            );
        }

        if (songs.isEmpty) {
            return buildEmptyLibrary(
                icon: Icons.music_off_rounded,
                title: 'Здесь пока тихо',
                subtitle:
                    'Добавь музыку на устройство и обнови библиотеку.',
            );
        }

        final visibleSongs = filteredSongs;

        if (visibleSongs.isEmpty) {
            return buildEmptyLibrary(
                icon: Icons.search_off_rounded,
                title: 'Ничего не найдено',
                subtitle:
                    'Попробуй изменить поисковый запрос.',
            );
        }

        return StreamBuilder<bool>(
            stream: widget.player.playingStream,
            initialData: widget.player.playing,
            builder: (context, snapshot) {
                final playing = snapshot.data ?? false;

                return RefreshIndicator(
                    color: accent,
                    backgroundColor: elevatedSurface,
                    onRefresh: loadSongs,
                    child: ListView.builder(
                        physics:
                            const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                            20,
                            12,
                            20,
                            20,
                        ),
                        itemCount: visibleSongs.length,
                        itemBuilder: (context, index) {
                            return buildSongTile(
                                visibleSongs[index],
                                index,
                                playing,
                            );
                        },
                    ),
                );
            },
        );
    }

    // ==================== MAIN UI ====================

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: background,
            body: SafeArea(
                child: Column(
                    children: [
                        buildHeader(),

                        const SizedBox(height: 22),

                        buildPlaylists(),

                        const SizedBox(height: 27),

                        buildLibraryHeader(),

                        const SizedBox(height: 12),

                        Expanded(
                            child: buildLibrary(),
                        ),

                        if (hasStarted && activeQueue.isNotEmpty)
                            TweenAnimationBuilder<double>(
                                key: const ValueKey('mini-player'),
                                tween: Tween(begin: 0.0, end: 1.0),
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, child) {
                                    return Opacity(
                                        opacity: value,
                                        child: Transform.translate(
                                            offset: Offset(0, 30 * (1 - value)),
                                            child: child,
                                        ),
                                    );
                                },
                                child:
                                Padding(
                                padding:EdgeInsetsGeometry.symmetric(horizontal: 10),
                                    child:BannerPlayer(
                                        player: widget.player,
                                        songs: activeQueue,
                                        onQueueChanged: () {
                                            if (!mounted) return;

                                            setState(() {
                                                currentIndex = widget.player.currentIndex;
                                                hasStarted = activeQueue.isNotEmpty;
                                            });
                                        },
                                    )
                                )
                            ),
                    ],
                ),
            ),
        );
    }
}
