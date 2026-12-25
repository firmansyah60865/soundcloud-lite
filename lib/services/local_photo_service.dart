import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class LocalPhotoService {
  final ImagePicker _picker = ImagePicker();

  Future<File?> pilihDanSimpanFoto() async {
    final XFile? selected = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1200,
    );

    if (selected == null) return null;

    final directory = await getApplicationDocumentsDirectory();
    final destination = File('${directory.path}/foto_profil.jpg');

    // Menyalin foto dari cache picker ke direktori permanen aplikasi.
    return File(selected.path).copy(destination.path);
  }

  Future<File?> ambilFotoTersimpan() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/foto_profil.jpg');
    return await file.exists() ? file : null;
  }

  Future<void> hapusFoto() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/foto_profil.jpg');
    if (await file.exists()) {
      await file.delete();
    }
  }
}