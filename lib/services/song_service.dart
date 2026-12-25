import 'package:firebase_database/firebase_database.dart';

import '../models/song.dart';

class SongService {
  final FirebaseDatabase _db = FirebaseDatabase.instance;

  Stream<List<Song>> watchSongs() => _db.ref('songs').onValue.map((event) {
        final data = (event.snapshot.value as Map?) ?? {};
        return data.entries
            .map((e) => Song.fromMap(e.key.toString(), e.value as Map))
            .toList()
          ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      });

  Stream<Set<String>> watchLikes(String uid) =>
      _db.ref('likes/$uid').onValue.map((event) {
        final data = (event.snapshot.value as Map?) ?? {};
        return data.keys.map((k) => k.toString()).toSet();
      });

  Future<void> simpan(Song song) {
    final songs = _db.ref('songs');
    final ref = song.id.isEmpty ? songs.push() : songs.child(song.id);
    return ref.set(song.toMap());
  }

  Future<void> hapus(String id) => _db.ref('songs/$id').remove();

  Future<void> setLike(String uid, String songId, bool liked) =>
      _db.ref('likes/$uid/$songId').set(liked ? true : null);
}
