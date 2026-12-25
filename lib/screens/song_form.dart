import 'package:flutter/material.dart';

import '../models/song.dart';
import '../services/song_service.dart';

class SongForm extends StatefulWidget {
  const SongForm({super.key, required this.uid, this.existing});

  final String uid;
  final Song? existing;

  @override
  State<SongForm> createState() => _SongFormState();
}

class _SongFormState extends State<SongForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _artist = TextEditingController(text: widget.existing?.artist);
  late final _url = TextEditingController(text: widget.existing?.audioUrl);
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await SongService().simpan(Song(
        id: widget.existing?.id ?? '',
        title: _title.text.trim(),
        artist: _artist.text.trim(),
        audioUrl: _url.text.trim(),
        ownerUid: widget.uid,
      ));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  Widget _field(TextEditingController c, String label) => TextFormField(
        controller: c,
        decoration: InputDecoration(labelText: label),
        validator: (v) =>
            v == null || v.trim().isEmpty ? '$label wajib diisi.' : null,
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.existing == null ? 'Tambah lagu' : 'Edit lagu'),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _field(_title, 'Judul'),
              _field(_artist, 'Artis'),
              _field(_url, 'Link MP3 (https)'),
            ]),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          FilledButton(
              onPressed: _saving ? null : _save, child: const Text('Simpan')),
        ],
      );
}
