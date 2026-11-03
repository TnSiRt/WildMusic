import 'package:flutter/material.dart';
import 'package:device_audio_query/device_audio_query.dart';
import 'package:wild_music/storage/theme.dart';

class SongPickerScreen extends StatefulWidget {
    const SongPickerScreen({
        super.key,
        required this.songs,
        required this.selectedIds,
    });

    final List<SongModel> songs;
    final List<int> selectedIds;

    @override
    State<SongPickerScreen> createState() => _SongPickerScreenState();
}

class _SongPickerScreenState extends State<SongPickerScreen> {
    late Set<int> selected;

    @override
    void initState() {
        super.initState();
        selected = widget.selectedIds.toSet();
    }

    void save() {
        Navigator.pop(context, selected.toList());
    }

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            backgroundColor: primaryColor,
            appBar: AppBar(
                backgroundColor: secondColor,
                foregroundColor: primaryColor,
                title: const Text("Выбор композиций"),
                actions: [
                    IconButton(
                        onPressed: save,
                        icon: const Icon(Icons.check),
                    ),
                ],
            ),
            body: Column(
                children: [
                    Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                            "Выбрано: ${selected.length}",
                            style: TextStyle(
                                color: secondColor,
                                fontSize: 18,
                            ),
                        ),
                    ),

                    Expanded(
                        child: ListView.builder(
                            itemCount: widget.songs.length,
                            itemBuilder: (context, index) {
                                final song = widget.songs[index];
                                final checked = selected.contains(song.id);

                                return CheckboxListTile(
                                    value: checked,
                                    activeColor: secondColor,
                                    checkColor: primaryColor,
                                    title: Text(
                                        song.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: secondColor),
                                    ),
                                    subtitle: Text(
                                        song.artist ?? "Unknown Artist",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            color: secondColor.withValues(
                                                alpha: 0.65,
                                            ),
                                        ),
                                    ),
                                    onChanged: (value) {
                                        setState(() {
                                            if (value == true) {
                                                selected.add(song.id);
                                            } else {
                                                selected.remove(song.id);
                                            }
                                        });
                                    },
                                );
                            },
                        ),
                    ),

                    Padding(
                        padding: const EdgeInsets.all(16),
                        child: SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                                onPressed: save,
                                icon: const Icon(Icons.check),
                                label: const Text("Сохранить"),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: secondColor,
                                    foregroundColor: primaryColor,
                                ),
                            ),
                        ),
                    ),
                ],
            ),
        );
    }
}
