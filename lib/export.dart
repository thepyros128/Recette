import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;

import 'store.dart';

/// Taille maximale du texte copié (le presse-papiers Android est limité à 1 Mo).
const kMaxExportLength = 350000;

/// Toutes les données en un seul texte, à coller dans « הבית שלנו ».
/// Les photos sont jointes en petit ; celles qui ne tiennent pas sont comptées
/// dans [skipped]. Ne modifie rien.
({String text, int skipped}) buildExport(MealStore store) {
  final data = store.toJson();
  var room = kMaxExportLength - jsonEncode(data).length;
  final photos = <String, String>{};
  var skipped = 0;
  for (final i in store.pantry) {
    if (i.photo.isEmpty || !File(i.photo).existsSync()) continue;
    try {
      final im = img.decodeImage(File(i.photo).readAsBytesSync());
      if (im == null) {
        skipped++;
        continue;
      }
      final turned = img.bakeOrientation(im);
      final small = turned.width >= turned.height
          ? img.copyResize(turned, width: 320)
          : img.copyResize(turned, height: 320);
      final b64 = base64Encode(img.encodeJpg(small, quality: 65));
      if (b64.length + 200 > room) {
        skipped++;
        continue;
      }
      room -= b64.length + 200;
      photos[i.photo] = b64;
    } catch (_) {
      skipped++;
    }
  }
  data['photos'] = photos;
  return (text: jsonEncode(data), skipped: skipped);
}
