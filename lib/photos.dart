import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Prend une photo (appareil photo ou galerie) et la copie dans le dossier
/// privé de l'app. Renvoie le chemin, ou null si annulé.
Future<String?> pickPhoto(ImageSource source) async {
  final picked = await ImagePicker()
      .pickImage(source: source, maxWidth: 1280, imageQuality: 75);
  if (picked == null) return null;
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}/photos');
  await dir.create(recursive: true);
  final path = '${dir.path}/${DateTime.now().microsecondsSinceEpoch}.jpg';
  await File(picked.path).copy(path);
  return path;
}

/// Supprime une photo de l'app. Par sécurité, seulement un fichier .jpg
/// directement dans le dossier « photos » de l'app (jamais ailleurs).
Future<void> deletePhoto(String path) async {
  if (path.isEmpty) return;
  try {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/photos').absolute.path;
    final file = File(path).absolute;
    if (file.parent.path != dir || !file.path.endsWith('.jpg')) return;
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      return;
    }
    await file.delete();
  } catch (_) {}
}

bool photoExists(String path) => path.isNotEmpty && File(path).existsSync();

/// Petite photo ronde ; touche pour l'agrandir.
class PhotoThumb extends StatelessWidget {
  const PhotoThumb({super.key, required this.path, this.size = 40, this.title = ''});

  final String path;
  final double size;
  final String title;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InteractiveViewer(child: Image.file(File(path))),
              if (title.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(title, style: Theme.of(ctx).textTheme.titleMedium),
                ),
            ],
          ),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(File(path),
            width: size, height: size, fit: BoxFit.cover, cacheWidth: (size * 3).round()),
      ),
    );
  }
}
