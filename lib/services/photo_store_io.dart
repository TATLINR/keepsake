import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

const String _photosFolderName = 'album_photos';

Future<String> persistPickedPhotoFile(XFile pickedFile, String id) async {
  final sourceFile = File(pickedFile.path);
  final docsDir = await getApplicationDocumentsDirectory();
  final photosDir = Directory('${docsDir.path}/$_photosFolderName');
  if (!await photosDir.exists()) {
    await photosDir.create(recursive: true);
  }

  final extension = _extractExtension(
      pickedFile.name.isNotEmpty ? pickedFile.name : pickedFile.path);
  final destinationPath = '${photosDir.path}/$id$extension';
  final copied = await sourceFile.copy(destinationPath);
  return copied.path;
}

Future<void> deleteStoredPhotoFile(String pathOrDataUri) async {
  if (pathOrDataUri.startsWith('data:')) return;
  try {
    final file = File(pathOrDataUri);
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {
    // Dosya zaten silinmişse sessizce geç.
  }
}

Future<String> migrateEmbeddedPhoto(String dataUri, String id) async => dataUri;

ImageProvider storedPhotoProvider(String source) => FileImage(File(source));

String _extractExtension(String path) {
  final dotIndex = path.lastIndexOf('.');
  if (dotIndex == -1 || dotIndex < path.lastIndexOf('/')) {
    return '.jpg';
  }
  final ext = path.substring(dotIndex).toLowerCase();
  if (ext.length > 6) return '.jpg';
  return ext;
}
