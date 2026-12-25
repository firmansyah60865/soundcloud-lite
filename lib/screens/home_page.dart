import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../providers/auth_provider.dart';
import '../services/local_photo_service.dart';
import '../services/song_service.dart';
import 'song_form.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _service = SongService();
  final _photoService = LocalPhotoService();
  final _player = AudioPlayer();
  final _uid = FirebaseAuth.instance.currentUser!.uid;
  late final _songs = _service.watchSongs();
  late final _likes = _service.watchLikes(_uid);

  File? _photo;
  Song? _current;
  List<Song> _queue = [];

  @override
  void initState() {
    super.initState();
    _photoService.ambilFotoTersimpan().then((f) {
      if (mounted) setState(() => _photo = f);
    });
    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) _skip(1);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _play(Song song, List<Song> queue) async {
    setState(() {
      _current = song;
      _queue = queue;
    });
    try {
      await _player.setUrl(song.audioUrl);
      _player.play();
    } catch (_) {
      if (!mounted || _current?.id != song.id) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lagu gagal diputar. Cek link MP3.')));
    }
  }

  void _skip(int step) {
    if (_queue.isEmpty) return;
    final i = _queue.indexWhere((s) => s.id == _current?.id);
    _play(_queue[(i + step) % _queue.length], _queue);
  }

  Future<void> _choosePhoto() async {
    final file = await _photoService.pilihDanSimpanFoto();
    if (file == null || !mounted) return;
    await FileImage(file).evict();
    if (mounted) setState(() => _photo = file);
  }

  void _openForm([Song? song]) => showDialog(
      context: context,
      builder: (_) => SongForm(uid: _uid, existing: song));

  // Sampul berwarna otomatis, warnanya mengikuti judul lagu.
  Widget _cover(Song song) {
    final color = Colors.primaries[
        song.title.hashCode.abs() % Colors.primaries.length];
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Colors.black87],
        ),
      ),
      child: const Icon(Icons.graphic_eq, color: Colors.white),
    );
  }

  Widget _list(List<Song> songs, Set<String> likes) {
    if (songs.isEmpty) return const Center(child: Text('Belum ada lagu.'));
    return ListView.builder(
      itemCount: songs.length,
      itemBuilder: (context, i) {
        final song = songs[i];
        final liked = likes.contains(song.id);
        return ListTile(
          selected: song.id == _current?.id,
          leading: _cover(song),
          title: Text(song.title,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(song.artist),
          onTap: () => _play(song, songs),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              icon: Icon(liked ? Icons.favorite : Icons.favorite_border),
              onPressed: () => _service.setLike(_uid, song.id, !liked),
            ),
            if (song.ownerUid == _uid)
              PopupMenuButton<String>(
                onSelected: (v) =>
                    v == 'edit' ? _openForm(song) : _service.hapus(song.id),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                ],
              ),
          ]),
        );
      },
    );
  }

  Widget _miniPlayer(Song song) => Material(
        elevation: 8,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            StreamBuilder<Duration>(
              stream: _player.positionStream,
              builder: (context, snap) {
                final max = (_player.duration?.inMilliseconds ?? 0).toDouble();
                final pos = (snap.data?.inMilliseconds ?? 0).toDouble();
                return Slider(
                  max: max,
                  value: pos.clamp(0, max),
                  onChanged: (v) =>
                      _player.seek(Duration(milliseconds: v.toInt())),
                );
              },
            ),
            ListTile(
              leading: _cover(song),
              title: Text(song.title, maxLines: 1),
              subtitle: Text(song.artist, maxLines: 1),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    icon: const Icon(Icons.skip_previous),
                    onPressed: () => _skip(-1)),
                StreamBuilder<bool>(
                  stream: _player.playingStream,
                  builder: (context, snap) {
                    final playing = snap.data ?? false;
                    return IconButton(
                      iconSize: 40,
                      icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                      onPressed: playing ? _player.pause : _player.play,
                    );
                  },
                ),
                IconButton(
                    icon: const Icon(Icons.skip_next),
                    onPressed: () => _skip(1)),
              ]),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('SoundCloud Lite'),
          leading: IconButton(
            tooltip: 'Ganti foto profil',
            onPressed: _choosePhoto,
            icon: CircleAvatar(
              backgroundImage: _photo == null ? null : FileImage(_photo!),
              child: _photo == null ? const Icon(Icons.person) : null,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Logout',
              icon: const Icon(Icons.logout),
              onPressed: () => context.read<AuthProvider>().logout(),
            ),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Lagu'), Tab(text: 'Favorit')]),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _openForm,
          child: const Icon(Icons.add),
        ),
        bottomNavigationBar:
            _current == null ? null : _miniPlayer(_current!),
        body: StreamBuilder<List<Song>>(
          stream: _songs,
          builder: (context, songSnap) {
            if (songSnap.hasError) {
              return const Center(child: Text('Gagal mengambil lagu.'));
            }
            if (!songSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return StreamBuilder<Set<String>>(
              stream: _likes,
              builder: (context, likeSnap) {
                final songs = songSnap.data!;
                final likes = likeSnap.data ?? {};
                return TabBarView(children: [
                  _list(songs, likes),
                  _list(songs.where((s) => likes.contains(s.id)).toList(), likes),
                ]);
              },
            );
          },
        ),
      ),
    );
  }
}