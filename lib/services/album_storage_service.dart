import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/album_models.dart';
import 'photo_store.dart';

class AlbumStorageService {
  AlbumStorageService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  static const String _albumsStorageKey = 'ani_albumu_albums_v1';
  static const String _decorsStorageKey = 'ani_albumu_decors_v1';

  final Uuid _uuid;

  final ValueNotifier<bool> saveFailed = ValueNotifier(false);

  Future<List<Album>> loadAlbums() => _loadList(
        _albumsStorageKey,
        Album.fromJson,
        isValid: (album) => album.id.isNotEmpty && album.pages.isNotEmpty,
      );

  Future<void> saveAlbums(List<Album> albums) =>
      _save(_albumsStorageKey, [for (final a in albums) a.toJson()]);

  Future<List<ShelfDecorItem>> loadDecors() =>
      _loadList(_decorsStorageKey, ShelfDecorItem.fromJson);

  Future<void> saveDecors(List<ShelfDecorItem> decors) =>
      _save(_decorsStorageKey, [for (final d in decors) d.toJson()]);

  /// Okunamayan kayıtlar tek tek atlanır. Bir şey atlandıysa ham veri
  /// `<anahtar>_yedek` altına kopyalanır, yani sonraki kayıt onu yok etmez.
  Future<List<T>> _loadList<T>(
    String key,
    T Function(Map<String, dynamic>) parse, {
    bool Function(T item)? isValid,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];

    final items = <T>[];
    var damaged = false;
    try {
      for (final entry in jsonDecode(raw) as List) {
        try {
          final item = parse(entry as Map<String, dynamic>);
          if (isValid?.call(item) ?? true) {
            items.add(item);
          } else {
            damaged = true;
          }
        } catch (_) {
          damaged = true;
        }
      }
    } catch (_) {
      damaged = true;
    }
    if (damaged) await prefs.setString('${key}_yedek', raw);
    return items;
  }

  Future<void> _save(String key, List<Map<String, dynamic>> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      saveFailed.value = !await prefs.setString(key, jsonEncode(items));
    } catch (e) {
      debugPrint('Kayıt yazılamadı: $e');
      saveFailed.value = true;
    }
  }

  /// Web'de eskiden kaydın içine gömülen fotoğrafları asıl depoya taşır.
  Future<List<Album>> migratePhotos(List<Album> albums) async {
    var changed = false;
    Future<String> move(String source) async {
      if (!source.startsWith('data:')) return source;
      final moved = await migrateEmbeddedPhoto(source, _uuid.v4());
      if (moved != source) changed = true;
      return moved;
    }

    final result = <Album>[];
    for (final album in albums) {
      final cover = album.customCoverPhotoPath;
      final pages = <AlbumPage>[];
      for (final page in album.pages) {
        pages.add(
          page.copyWith(
            photoPaths: [for (final path in page.photoPaths) await move(path)],
          ),
        );
      }
      result.add(
        album.copyWith(
          customCoverPhotoPath: cover == null ? null : await move(cover),
          pages: pages,
        ),
      );
    }
    if (changed) await saveAlbums(result);
    return result;
  }

  Future<String> persistPhoto(XFile pickedFile) {
    return persistPickedPhotoFile(pickedFile, _uuid.v4());
  }

  Future<void> deletePhotoFile(String photoPath) {
    if (photoPath.isEmpty) return Future.value();
    return deleteStoredPhotoFile(photoPath);
  }
}
