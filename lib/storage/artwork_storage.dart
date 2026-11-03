import 'dart:typed_data';

import 'package:device_audio_query/device_audio_query.dart';
import 'package:flutter/foundation.dart';

class ArtworkCache {
    ArtworkCache._();

    static final DeviceAudioQuery _query = DeviceAudioQuery();

    static final Map<int, Uint8List?> _cache = {};
    static final Map<int, Future<Uint8List?>> _pending = {};

    static Future<Uint8List?> get(int songId) {
        if (_cache.containsKey(songId)) {
            return Future.value(_cache[songId]);
        }
        debugPrint("loading cache image");

        return _pending.putIfAbsent(songId, () async {
            try {
                final bytes = await _query.queryArtwork(
                    id: songId,
                    type: ArtworkType.audio,
                );

                // Простой кеш с ограничением на число записей.
                if (_cache.length >= 30) {
                    _cache.remove(_cache.keys.first);
                }

                _cache[songId] = bytes;
                return bytes;
            } catch (error) {
                debugPrint('Artwork error ($songId): $error');
                return null;
            } finally {
                _pending.remove(songId);
            }
        });
    }
}

