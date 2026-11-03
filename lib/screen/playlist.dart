import 'dart:math' as math;

import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:wild_music/model/playlist.dart';
import 'package:wild_music/screen/song_piuker.dart';
import 'package:wild_music/storage/theme.dart';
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
        foreground.withValues(alpha: 0.055),
        background,
    );

    Color get borderColor =>
        foreground.withValues(alpha: 0.10);

    Color get accentForeground =>
        ThemeData.estimateBrightnessForColor(accent) ==
                Brightness.dark
            ? Colors.white
            : Colors.black;

    // ==================== DATA ====================

    List<SongModel> get tracks {
        final lookup = {
            for (final song in widget.songs) song.id: song,
        };

        return widget.playlist.songIds
            .map((id) => lookup[id])
            .whereType<SongModel>()
            .toList();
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

    // ==================== ACTIONS ====================

    Future<void> addSongs() async {
        final selectedIds = await Navigator.push<List<int>>(
            context,
            MaterialPageRoute(
                builder: (context) => SongPickerScreen(
                    songs: widget.songs,
                    selectedIds: List<int>.of(
                        widget.playlist.songIds,
                    ),
                ),
            ),
        );

        if (!mounted || selectedIds == null) return;

        setState(() {
            widget.playlist.songIds = selectedIds;
        });

        widget.onChanged(widget.playlist);
    }

    Future<void> play(
        int index, {
        bool shuffle = false,
    }) async {
        final selected = tracks;

        if (selected.isEmpty) return;

        await widget.onPlay(selected, index, shuffle);
    }

    Future<void> deletePlaylist() async {
        final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
                backgroundColor: background,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(
                        color: Colors.redAccent.withValues(alpha: 0.4),
                    ),
                ),
                title: const Row(
                    children: [
                        Icon(
                            Icons.delete_forever_rounded,
                            color: Colors.redAccent,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                            child: Text(
                                'Удалить плейлист?',
                                style: TextStyle(color: Colors.white),
                            ),
                        ),
                    ],
                ),
                content: Text(
                    'Плейлист «${widget.playlist.name}» будет удалён. '
                    'Сами музыкальные файлы останутся на устройстве.',
                    style: TextStyle(color: muted),
                ),
                actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: Text(
                            'Отмена',
                            style: TextStyle(color: foreground),
                        ),
                    ),
                    FilledButton.icon(
                        onPressed: () {
                            Navigator.pop(dialogContext, true);
                        },
                        style: FilledButton.styleFrom(
                            backgroundColor: Colors.redAccent,
                            foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Удалить'),
                    ),
                ],
            ),
        );

        if (confirmed != true || !mounted) return;

        Navigator.pop(context, true);
    }

    void removeSong(SongModel song) {
        final index = widget.playlist.songIds.indexOf(song.id);

        if (index < 0) return;

        setState(() {
            widget.playlist.songIds.removeAt(index);
        });

        widget.onChanged(widget.playlist);

        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                behavior: SnackBarBehavior.floating,
                backgroundColor: Color.alphaBlend(
                    foreground.withValues(alpha: 0.14),
                    background,
                ),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                ),
                content: Text(
                    'Трек удалён из плейлиста',
                    style: TextStyle(color: foreground),
                ),
                action: SnackBarAction(
                    label: 'Вернуть',
                    textColor: accent,
                    onPressed: () {
                        if (!mounted) return;

                        setState(() {
                            final insertIndex = index.clamp(
                                0,
                                widget.playlist.songIds.length,
                            );

                            widget.playlist.songIds.insert(
                                insertIndex,
                                song.id,
                            );
                        });

                        widget.onChanged(widget.playlist);
                    },
                ),
            ),
        );
    }

    // ==================== COVER ====================

    Widget buildCover(
        List<SongModel> selected,
        double size,
    ) {
        return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                    BoxShadow(
                        color: accent.withValues(alpha: 0.17),
                        blurRadius: 36,
                        spreadRadius: 1,
                        offset: const Offset(0, 14),
                    ),
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                    ),
                ],
            ),
            child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 2,
                            crossAxisSpacing: 2,
                        ),
                    itemCount: 4,
                    itemBuilder: (context, index) {
                        if (index >= selected.length) {
                            return ColoredBox(
                                color: Color.alphaBlend(
                                    accent.withValues(alpha: 0.16),
                                    background,
                                ),
                                child: Icon(
                                    Icons.music_note_rounded,
                                    color: accent,
                                    size: 32,
                                ),
                            );
                        }

                        return LayoutBuilder(
                            builder: (context, constraints) {
                                return SongArtwork(
                                    key: ValueKey(selected[index].id),
                                    song: selected[index],
                                    size: constraints.maxWidth,
                                    radius: 0,
                                );
                            },
                        );
                    },
                ),
            ),
        );
    }

    // ==================== HEADER ====================

    Widget buildHeader() {
        return Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 20, 8),
            child: Row(
                children: [
                    IconButton(
                        tooltip: 'Назад',
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: foreground,
                            size: 21,
                        ),
                    ),

                    Expanded(
                        child: Column(
                            children: [
                                Text(
                                    'ТВОЯ КОЛЛЕКЦИЯ',
                                    style: TextStyle(
                                        color: muted,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 2,
                                    ),
                                ),
                            ],
                        ),
                    ),

                    SizedBox(
                        width: 48,
                        child: IconButton(
                            onPressed:deletePlaylist, 
                            icon:Icon(
                                Icons.delete,
                                color: accent,
                                size: 27,
                            )
                        ),
                    ),
                ],
            ),
        );
    }

    // ==================== HERO ====================

    Widget buildHero(List<SongModel> selected) {
        return LayoutBuilder(
            builder: (context, constraints) {
                final coverSize = math.min(
                    constraints.maxWidth - 56,
                    210.0,
                );

                return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(
                        20,
                        28,
                        20,
                        24,
                    ),
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                                Color.alphaBlend(
                                    accent.withValues(alpha: 0.17),
                                    background,
                                ),
                                surface,
                                background,
                            ],
                        ),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                            color: accent.withValues(alpha: 0.22),
                        ),
                    ),
                    child: Column(
                        children: [
                            buildCover(selected, coverSize),

                            const SizedBox(height: 26),

                            Text(
                                widget.playlist.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: foreground,
                                    fontSize: 27,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.8,
                                ),
                            ),

                            const SizedBox(height: 9),

                            Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                    Icon(
                                        Icons.library_music_rounded,
                                        color: accent,
                                        size: 16,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                        '${selected.length} композиций',
                                        style: TextStyle(
                                            color: muted,
                                            fontSize: 13,
                                        ),
                                    ),
                                ],
                            ),

                            const SizedBox(height: 27),

                            Row(
                                children: [
                                    Expanded(
                                        child: SizedBox(
                                            height: 54,
                                            child: FilledButton.icon(
                                                onPressed: selected.isEmpty
                                                    ? null
                                                    : () => play(0),
                                                icon: const Icon(
                                                    Icons.play_arrow_rounded,
                                                    size: 27,
                                                ),
                                                label: const Text(
                                                    'Слушать',
                                                ),
                                                style: FilledButton.styleFrom(
                                                    backgroundColor: accent,
                                                    foregroundColor:
                                                        accentForeground,
                                                    disabledBackgroundColor:
                                                        foreground.withValues(
                                                            alpha: 0.10,
                                                        ),
                                                    disabledForegroundColor:
                                                        muted,
                                                    textStyle:
                                                        const TextStyle(
                                                            fontSize: 15,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                        ),
                                                    shape:
                                                        RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        16,
                                                                    ),
                                                        ),
                                                ),
                                            ),
                                        ),
                                    ),

                                    const SizedBox(width: 12),

                                    SizedBox(
                                        width: 54,
                                        height: 54,
                                        child: IconButton.filled(
                                            tooltip: 'Перемешать',
                                            onPressed: selected.isEmpty
                                                ? null
                                                : () => play(
                                                    0,
                                                    shuffle: true,
                                                ),
                                            style: IconButton.styleFrom(
                                                backgroundColor:
                                                    accent.withValues(
                                                        alpha: 0.13,
                                                    ),
                                                foregroundColor: accent,
                                                disabledBackgroundColor:
                                                    surface,
                                                shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            16,
                                                        ),
                                                    side: BorderSide(
                                                        color: accent.withValues(
                                                            alpha: 0.25,
                                                        ),
                                                    ),
                                                ),
                                            ),
                                            icon: const Icon(
                                                Icons.shuffle_rounded,
                                                size: 25,
                                            ),
                                        ),
                                    ),
                                ],
                            ),
                        ],
                    ),
                );
            },
        );
    }

    // ==================== SECTION HEADER ====================

    Widget buildSectionHeader(int count) {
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
                        Icons.music_note_rounded,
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
                                'Композиции',
                                style: TextStyle(
                                    color: foreground,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                                '$count треков в плейлисте',
                                style: TextStyle(
                                    color: muted,
                                    fontSize: 12,
                                ),
                            ),
                        ],
                    ),
                ),

                Material(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                        onTap: addSongs,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                                border: Border.all(
                                    color: borderColor,
                                ),
                                borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                                Icons.add_rounded,
                                color: accent,
                                size: 25,
                            ),
                        ),
                    ),
                ),
            ],
        );
    }

    // ==================== SONG TILE ====================

    Widget buildSongTile(
        SongModel song,
        int index,
    ) {
        return Material(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
                onTap: () => play(index),
                child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                    ),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: borderColor,
                        ),
                    ),
                    child: Row(
                        children: [
                            ClipRRect(
                                borderRadius: BorderRadius.circular(12),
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
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                color: foreground,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                            ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                            songArtist(song),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                color: muted,
                                                fontSize: 12,
                                            ),
                                        ),
                                    ],
                                ),
                            ),

                            const SizedBox(width: 7),

                            IconButton(
                                tooltip: 'Удалить из плейлиста',
                                onPressed: () => removeSong(song),
                                icon: Icon(
                                    Icons.remove_circle_outline_rounded,
                                    color: muted,
                                    size: 23,
                                ),
                            ),
                        ],
                    ),
                ),
            ),
        );
    }

    // ==================== EMPTY STATE ====================

    Widget buildEmptyState() {
        return Padding(
            padding: const EdgeInsets.symmetric(
                vertical: 28,
                horizontal: 16,
            ),
            child: Center(
                child: Column(
                    children: [
                        Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.11),
                                shape: BoxShape.circle,
                            ),
                            child: Icon(
                                Icons.playlist_add_rounded,
                                color: accent,
                                size: 35,
                            ),
                        ),

                        const SizedBox(height: 17),

                        Text(
                            'Здесь пока тихо',
                            style: TextStyle(
                                color: foreground,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                            ),
                        ),

                        const SizedBox(height: 7),

                        Text(
                            'Добавь любимые композиции,\nчтобы собрать свою коллекцию.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: muted,
                                height: 1.5,
                                fontSize: 13,
                            ),
                        ),

                        const SizedBox(height: 18),

                        OutlinedButton.icon(
                            onPressed: addSongs,
                            icon: const Icon(
                                Icons.add_rounded,
                            ),
                            label: const Text('Добавить музыку'),
                            style: OutlinedButton.styleFrom(
                                foregroundColor: accent,
                                side: BorderSide(
                                    color: accent.withValues(alpha: 0.35),
                                ),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 13,
                                ),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                ),
                            ),
                        ),
                    ],
                ),
            ),
        );
    }

    // ==================== MAIN UI ====================

    @override
    Widget build(BuildContext context) {
        final selected = tracks;

        return Scaffold(
            backgroundColor: background,
            body: SafeArea(
                child: Column(
                    children: [
                        buildHeader(),

                        Expanded(
                            child: CustomScrollView(
                                physics: const BouncingScrollPhysics(),
                                slivers: [
                                    SliverPadding(
                                        padding: const EdgeInsets.fromLTRB(
                                            18,
                                            18,
                                            18,
                                            28,
                                        ),
                                        sliver: SliverToBoxAdapter(
                                            child: buildHero(selected),
                                        ),
                                    ),

                                    SliverPadding(
                                        padding: const EdgeInsets.fromLTRB(
                                            20,
                                            0,
                                            20,
                                            18,
                                        ),
                                        sliver: SliverToBoxAdapter(
                                            child: buildSectionHeader(
                                                selected.length,
                                            ),
                                        ),
                                    ),

                                    if (selected.isEmpty)
                                        SliverToBoxAdapter(
                                            child: buildEmptyState(),
                                        )
                                    else
                                        SliverPadding(
                                            padding:
                                                const EdgeInsets.fromLTRB(
                                                    18,
                                                    0,
                                                    18,
                                                    30,
                                                ),
                                            sliver: SliverList(
                                                delegate:
                                                    SliverChildBuilderDelegate(
                                                        (context, index) {
                                                            return Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .only(
                                                                            bottom:
                                                                                9,
                                                                        ),
                                                                child:
                                                                    buildSongTile(
                                                                        selected[index],
                                                                        index,
                                                                    ),
                                                            );
                                                        },
                                                        childCount:
                                                            selected.length,
                                                    ),
                                            ),
                                        ),
                                ],
                            ),
                        ),
                    ],
                ),
            ),
        );
    }
}
