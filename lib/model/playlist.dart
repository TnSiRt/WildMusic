class MusicPlaylist {
    final String id;
    String name;
    List<int> songIds;

    MusicPlaylist({
        required this.id,
        required this.name,
        required this.songIds,
    });

    Map<String, dynamic> toJson() {
        return {
            'id': id,
            'name': name,
            'songIds': songIds,
        };
    }

    factory MusicPlaylist.fromJson(Map<String, dynamic> json) {
        return MusicPlaylist(
            id: json['id'] as String,
            name: json['name'] as String,
            songIds: List<int>.from(json['songIds']),
        );
    }
}
