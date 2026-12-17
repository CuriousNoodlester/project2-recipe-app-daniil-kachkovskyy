import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  final String uid;
  StorageService(this.uid);
  Reference folder(String recipe) =>
      FirebaseStorage.instance.ref('users/$uid/recipes/$recipe');
  Future<List<Reference>> files(String recipe) async {
    final items = (await folder(recipe).listAll()).items.toList();
    items.sort((a, b) => a.name.compareTo(b.name));
    return items;
  }

  static String slot(Iterable<String> names, bool video) {
    if (video) {
      if (names.contains('tutorial')) {
        throw StateError('Remove o vídeo atual antes de adicionar outro.');
      }
      return 'tutorial';
    }
    for (int i = 1; i <= 6; i++) {
      if (!names.contains('photo$i')) return 'photo$i';
    }
    throw StateError('Limite de 6 fotografias por receita.');
  }

  static String mime(String path, bool video, int bytes) {
    if (bytes <= 0) throw StateError('O ficheiro está vazio.');
    if (bytes > (video ? 25 : 3) * 1024 * 1024) {
      throw StateError(
        video
            ? 'O vídeo excede 25 MiB. Escolhe um mais curto.'
            : 'A imagem excede 3 MiB.',
      );
    }
    final ext = path.toLowerCase().split('.').last;
    if (video) {
      if (ext != 'mp4') throw StateError('Escolhe um vídeo MP4.');
      return 'video/mp4';
    }
    return switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'png' => 'image/png',
      _ => throw StateError('Escolhe uma imagem JPEG, PNG ou WebP.'),
    };
  }

  Future<void> upload(
    String recipe,
    XFile file,
    bool video,
    Iterable<String> names,
    void Function(double) progress,
  ) async {
    final type = mime(file.path, video, await file.length());
    final ref = folder(recipe).child(slot(names, video));
    final task = ref.putFile(
      File(file.path),
      SettableMetadata(contentType: type),
    );
    final subscription = task.snapshotEvents.listen((s) {
      if (s.totalBytes > 0) progress(s.bytesTransferred / s.totalBytes);
    }, onError: (Object _) {}); // The awaited task reports upload errors.
    try {
      await task;
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> remove(Reference ref) async {
    try {
      await ref.delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }

  Future<void> clear(String recipe) async {
    final current = await files(recipe);
    for (final ref in current) {
      await remove(ref);
    }
  }
}
