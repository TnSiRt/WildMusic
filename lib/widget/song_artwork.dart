import 'dart:typed_data';

import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/material.dart';
import 'package:wild_music/storage/artwork_storage.dart';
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
    late Future<Uint8List?> artwork;

    @override
    void initState() {
        super.initState();
        loadArtwork();
    }

    @override
    void didUpdateWidget(covariant SongArtwork oldWidget) {
        super.didUpdateWidget(oldWidget);

        if (oldWidget.song.id != widget.song.id) {
            loadArtwork();
        }
    }

    void loadArtwork() {
        artwork = ArtworkCache.get(widget.song.id);
    }

    @override
    Widget build(BuildContext context) {
        final pixelRatio = MediaQuery.devicePixelRatioOf(context);
        final decodeSize = (widget.size * pixelRatio).ceil();

        return ClipRRect(
            borderRadius: BorderRadius.circular(widget.radius),
            child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: FutureBuilder<Uint8List?>(
                    future: artwork,
                    builder: (context, snapshot) {
                        final bytes = snapshot.data;

                        if (bytes == null) {
                            return Container(
                                color: secondColor,
                                alignment: Alignment.center,
                                child: Icon(
                                    Icons.music_note,
                                    color: primaryColor,
                                ),
                            );
                        }

                        return Image.memory(
                            bytes,
                            width: widget.size,
                            height: widget.size,
                            cacheWidth: decodeSize,
                            cacheHeight: decodeSize,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                        );
                    },
                ),
            ),
        );
    }
}
