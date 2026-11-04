
import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'package:wild_music/storage/theme.dart';
import 'package:wild_music/widget/song_artwork.dart';

class QueueScreen extends StatefulWidget {
    const QueueScreen({
        super.key,
        required this.player,
        required this.songs,
        required this.onQueueChanged,
    });

    final AudioPlayer player;
    final List<SongModel> songs;
    final VoidCallback onQueueChanged;

    @override
    State<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen> {
    bool busy = false;

    Color get foreground =>
        ThemeData.estimateBrightnessForColor(primaryColor) ==
                Brightness.dark
            ? Colors.white
            : Colors.black;

    Color get surface => Color.alphaBlend(
        foreground.withValues(alpha: 0.06),
        primaryColor,
    );

    void showMessage(String message) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
        );
    }

    // ==================== REORDER ====================

    Future<void> reorder(int oldIndex, int newIndex) async {
        if (busy) return;

        if (widget.player.shuffleModeEnabled) {
            showMessage('Сначала отключи перемешивание');
            return;
        }

        if (newIndex > oldIndex) newIndex--;

        if (oldIndex == newIndex) return;

        setState(() => busy = true);

        try {
            await widget.player.moveAudioSource(
                oldIndex,
                newIndex,
            );

            final song = widget.songs.removeAt(oldIndex);
            widget.songs.insert(newIndex, song);

            widget.onQueueChanged();
        } catch (error) {
            showMessage('Ошибка перемещения: $error');
        } finally {
            if (mounted) {
                setState(() => busy = false);
            }
        }
    }

    // ==================== REMOVE ====================

    Future<void> removeSong(int index) async {
        if (busy) return;

        setState(() => busy = true);

        try {
            await widget.player.removeAudioSourceAt(index);

            widget.songs.removeAt(index);
            widget.onQueueChanged();
        } catch (error) {
            showMessage('Ошибка удаления из очереди: $error');
        } finally {
            if (mounted) {
                setState(() => busy = false);
            }
        }
    }

    // ==================== PLAY ====================

    Future<void> playSong(int index) async {
        if (busy) return;

        try {
            await widget.player.seek(
                Duration.zero,
                index: index,
            );
        } catch (error) {
            showMessage('Не удалось выбрать трек: $error');
        }
    }

    // ==================== TILE ====================

    Widget buildSongTile(
        SongModel song,
        int index,
        bool isCurrent,
        Key itemKey,
    ) {
        return Card(
            key: itemKey,
            margin: const EdgeInsets.only(bottom: 8),
            elevation: 0,
            color: isCurrent
                ? Color.alphaBlend(
                    secondColor.withValues(alpha: 0.14),
                    primaryColor,
                )
                : surface,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
            ),
            child: ListTile(
                onTap: busy ? null : () => playSong(index),

                leading: SongArtwork(
                    song: song,
                    size: 48,
                    radius: 10,
                ),

                title: Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: isCurrent
                            ? secondColor
                            : foreground,
                        fontWeight: FontWeight.w600,
                    ),
                ),

                subtitle: Text(
                    song.artist ?? 'Неизвестный исполнитель',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: foreground.withValues(alpha: 0.55),
                    ),
                ),

                trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                        if (isCurrent)
                            Icon(
                                Icons.equalizer_rounded,
                                color: secondColor,
                                size: 20,
                            ),

                        IconButton(
                            tooltip: 'Убрать из очереди',
                            onPressed: busy
                                ? null
                                : () => removeSong(index),
                            icon: Icon(
                                Icons.close_rounded,
                                color: foreground,
                            ),
                        ),

                        ReorderableDragStartListener(
                            index: index,
                            enabled: !busy &&
                                !widget.player.shuffleModeEnabled,
                            child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(
                                    Icons.drag_handle_rounded,
                                    color: foreground,
                                ),
                            ),
                        ),
                    ],
                ),
            ),
        );
    }

    // ==================== BUILD ====================

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            backgroundColor: primaryColor,

            appBar: AppBar(
                title: const Text('Очередь воспроизведения'),
                backgroundColor: primaryColor,
                foregroundColor: foreground,
                elevation: 0,
            ),

            body: widget.songs.isEmpty
                ? Center(
                    child: Text(
                        'Очередь пуста',
                        style: TextStyle(color: foreground),
                    ),
                )
                : StreamBuilder<int?>(
                    stream: widget.player.currentIndexStream,
                    initialData: widget.player.currentIndex,

                    builder: (context, snapshot) {
                        final currentIndex = snapshot.data;
                        final sequence = widget.player.sequence;

                        return ReorderableListView.builder(
                            buildDefaultDragHandles: false,

                            padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                            ),

                            itemCount: widget.songs.length,
                            onReorder: reorder,

                            itemBuilder: (context, index) {
                                final song = widget.songs[index];

                                // Идентичность элемента привязана
                                // к AudioSource, а не к позиции.
                                final key = index < sequence.length
                                    ? ObjectKey(sequence[index])
                                    : ValueKey('fallback-$index-${song.id}');

                                return buildSongTile(
                                    song,
                                    index,
                                    index == currentIndex,
                                    key,
                                );
                            },
                        );
                    },
                ),
        );
    }
}

