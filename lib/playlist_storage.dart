
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:wild_music/model/playlist.dart';

class PlaylistStorage {
    static const String key = 'music_playlists';

    final SharedPreferencesAsync prefs = SharedPreferencesAsync();

    Future<List<MusicPlaylist>> load() async {
        final data = await prefs.getString(key);

        if (data == null) return [];

        final decoded = jsonDecode(data) as List;

        return decoded.map((item) {
            return MusicPlaylist.fromJson(
                Map<String, dynamic>.from(item),
            );
        }).toList();
    }

    Future<void> save(List<MusicPlaylist> playlists) async {
        final data = playlists.map((playlist) {
            return playlist.toJson();
        }).toList();

        await prefs.setString(key, jsonEncode(data));
    }
}

