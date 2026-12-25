import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

import 'photo_store_io.dart' if (dart.library.js_interop) 'photo_store_web.dart'
    as impl;

/// Fotoğrafı kalıcı depoya kopyalar ve kayıtta tutulacak adresini döner.
Future<String> persistPickedPhotoFile(XFile file, String id) =>
    impl.persistPickedPhotoFile(file, id);

Future<void> deleteStoredPhotoFile(String source) =>
    impl.deleteStoredPhotoFile(source);

/// `data:` olarak gömülü fotoğrafı depoya taşır; taşınamazsa aynısını döner.
Future<String> migrateEmbeddedPhoto(String dataUri, String id) =>
    impl.migrateEmbeddedPhoto(dataUri, id);

ImageProvider storedPhotoProvider(String source) {
  if (source.startsWith('data:')) {
    return MemoryImage(UriData.parse(source).contentAsBytes());
  }
  return impl.storedPhotoProvider(source);
}
