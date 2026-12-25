import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:web/web.dart' as web;

// localStorage yaklaşık 5 MB ile sınırlı; birkaç fotoğrafta doluyor. Fotoğraf
// baytları bu yüzden IndexedDB'de, kayıtta yalnızca `idb:<id>` adresi durur.
const String _scheme = 'idb:';
const String _store = 'photos';

Future<web.IDBDatabase>? _database;

Future<web.IDBDatabase> _open() => _database ??= () async {
      final request = web.window.indexedDB.open('ani_albumu', 1);
      request.onupgradeneeded = (web.Event _) {
        (request.result as web.IDBDatabase).createObjectStore(_store);
      }.toJS;
      return await _complete(request) as web.IDBDatabase;
    }();

Future<JSAny?> _complete(web.IDBRequest request) {
  final completer = Completer<JSAny?>();
  request.onsuccess = (web.Event _) {
    completer.complete(request.result);
  }.toJS;
  request.onerror = (web.Event _) {
    completer.completeError(
      StateError(request.error?.message ?? 'IndexedDB hatası'),
    );
  }.toJS;
  return completer.future;
}

Future<web.IDBObjectStore> _objects(String mode) async {
  final db = await _open();
  return db.transaction(_store.toJS, mode).objectStore(_store);
}

Future<String> _put(Uint8List bytes, String id) async {
  final store = await _objects('readwrite');
  await _complete(store.put(bytes.toJS, id.toJS));
  return '$_scheme$id';
}

Future<String> persistPickedPhotoFile(XFile file, String id) async =>
    _put(await file.readAsBytes(), id);

Future<void> deleteStoredPhotoFile(String source) async {
  if (!source.startsWith(_scheme)) return;
  final store = await _objects('readwrite');
  await _complete(store.delete(source.substring(_scheme.length).toJS));
}

Future<String> migrateEmbeddedPhoto(String dataUri, String id) async {
  try {
    final bytes = base64Decode(dataUri.substring(dataUri.indexOf(',') + 1));
    return await _put(bytes, id);
  } catch (e) {
    debugPrint('Fotoğraf taşınamadı: $e');
    return dataUri;
  }
}

ImageProvider storedPhotoProvider(String source) {
  if (source.startsWith(_scheme)) {
    return _IdbImage(source.substring(_scheme.length));
  }
  return NetworkImage(source);
}

@immutable
class _IdbImage extends ImageProvider<_IdbImage> {
  const _IdbImage(this.id);

  final String id;

  @override
  Future<_IdbImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_IdbImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final store = await _objects('readonly');
    final value = await _complete(store.get(id.toJS));
    if (value == null) throw StateError('Fotoğraf bulunamadı: $id');
    final bytes = (value as JSUint8Array).toDart;
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) => other is _IdbImage && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
