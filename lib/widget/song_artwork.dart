import 'dart:typed_data';
import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:wild_music/storage/theme.dart';

class SongArtwork extends StatefulWidget {
    const SongArtwork({
        super.key,
        required this.song,
        this.size = 48,
        this.radius = 10,
    });

    final SongModel song;
    final double size;
    final double radius;

    @override
    State<SongArtwork> createState() => _SongArtworkState();
}

class _SongArtworkState extends State<SongArtwork> {
    static final Map<int, Future<Uint8List?>> _cache = {};
    final DeviceAudioQuery audioQuery = DeviceAudioQuery();
    late Future<Uint8List?> artwork;

    @override
    void initState() {
        super.initState();
        loadArtwork();
    }

    @override
    void didUpdateWidget(covariant SongArtwork oldWidget) {
        super.didUpdateWidget(oldWidget);
        if (oldWidget.song.id != widget.song.id) loadArtwork();
    }

    void loadArtwork() {
        artwork = _cache.putIfAbsent(widget.song.id, () async {
            try {
                return await audioQuery.queryArtwork(
                    id: widget.song.id,
                    type: ArtworkType.audio,
                );
            } catch (error) {
                debugPrint('Artwork error: $error');
                return null;
            }
        });
    }

    @override
    Widget build(BuildContext context) {
        return ClipRRect(
            borderRadius: BorderRadius.circular(widget.radius),
            child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: FutureBuilder<Uint8List?>(
                    future: artwork,
                    builder: (context, snapshot) {
                        final image = snapshot.data;
                        return Container(
                            color: secondColor,
                            child: image != null
                                ? Image.memory(image, fit: BoxFit.cover)
                                : Icon(Icons.music_note, color: primaryColor),
                        );
                    },
                ),
            ),
        );
    }
}
