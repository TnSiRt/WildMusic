import 'package:flutter/services.dart';

class MediaService {
    static const MethodChannel _channel =
        MethodChannel('wild_music/media');

    static Future<bool> deleteSong(int songId) async {
        final result = await _channel.invokeMethod<bool>(
            'deleteSong',
            {'id': songId},
        );

        return result ?? false;
    }

    static Future<bool> canManageMedia() async {
        return await _channel.invokeMethod<bool>(
            'canManageMedia',
        ) ?? false;
    }

    static Future<void> requestManageMedia() async {
        await _channel.invokeMethod(
            'requestManageMedia',
        );
    }
}

