class Song {
  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.audioUrl,
    required this.ownerUid,
  });

  final String id, title, artist, audioUrl, ownerUid;

  Map<String, dynamic> toMap() => {
        'title': title,
        'artist': artist,
        'audioUrl': audioUrl,
        'ownerUid': ownerUid,
      };

  factory Song.fromMap(String id, Map<dynamic, dynamic> map) => Song(
        id: id,
        title: (map['title'] ?? '').toString(),
        artist: (map['artist'] ?? '').toString(),
        audioUrl: (map['audioUrl'] ?? '').toString(),
        ownerUid: (map['ownerUid'] ?? '').toString(),
      );
}
