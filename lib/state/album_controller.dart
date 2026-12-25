import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../models/album_models.dart';
import '../services/album_storage_service.dart';

class AlbumController extends ChangeNotifier {
  AlbumController({
    AlbumStorageService? storageService,
    Uuid? uuid,
  })  : _storage = storageService ?? AlbumStorageService(),
        _uuid = uuid ?? const Uuid();

  static const int slotsPerShelf = 5;
  static const int minShelfCount = 3;

  final AlbumStorageService _storage;
  final Uuid _uuid;

  List<Album> _albums = [];
  List<ShelfDecorItem> _decors = [];
  bool _isLoading = true;

  List<Album> get albums => List.unmodifiable(_albums);
  List<ShelfDecorItem> get decors => List.unmodifiable(_decors);
  bool get isLoading => _isLoading;

  /// Son kayıt diske yazılamadıysa `true`; ekranda uyarı gösterilir.
  ValueListenable<bool> get saveFailed => _storage.saveFailed;

  int get shelfCount {
    var maxShelf = minShelfCount - 1;
    for (final album in _albums) {
      if (album.shelfIndex != null && album.shelfIndex! > maxShelf) {
        maxShelf = album.shelfIndex!;
      }
    }
    for (final decor in _decors) {
      if (decor.shelfIndex > maxShelf) {
        maxShelf = decor.shelfIndex;
      }
    }
    // En altta yeni ekleme için boş yer olsun
    final hasAnyOnLast = _albums.any((a) => a.shelfIndex == maxShelf) ||
        _decors.any((d) => d.shelfIndex == maxShelf);
    return hasAnyOnLast ? maxShelf + 2 : maxShelf + 1;
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    final loaded = await _storage.migratePhotos(await _storage.loadAlbums());
    _decors = List.of(await _storage.loadDecors());

    if (loaded.isEmpty) {
      final now = DateTime.now();
      _albums = [
        Album(
          id: _uuid.v4(),
          title: 'İlk Anı Albümüm',
          subtitle: 'Fotoğraflarını ve notlarını burada sakla',
          themeStyle: AlbumThemeStyle.polaroid,
          shelfIndex: 0,
          slotIndex: 0,
          pages: [
            AlbumPage(
              id: _uuid.v4(),
              title: '',
              note: '',
              date: now,
              layout: PageLayout.duo,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        ),
      ];
      await _storage.saveAlbums(_albums);
    } else {
      _albums = List.of(loaded);
      final normalized = _normalizeShelfPositions();
      if (normalized) {
        await _storage.saveAlbums(_albums);
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  bool _normalizeShelfPositions() {
    var changed = false;
    final occupied = <String>{};
    for (final decor in _decors) {
      occupied.add('${decor.shelfIndex}:${decor.slotIndex}');
    }

    for (var i = 0; i < _albums.length; i++) {
      final album = _albums[i];
      final hasValidPos = album.shelfIndex != null &&
          album.slotIndex != null &&
          album.shelfIndex! >= 0 &&
          album.slotIndex! >= 0 &&
          album.slotIndex! < slotsPerShelf &&
          !occupied.contains('${album.shelfIndex}:${album.slotIndex}');

      if (hasValidPos) {
        occupied.add('${album.shelfIndex}:${album.slotIndex}');
      } else {
        final pos = _findFirstFreeSlot(occupied);
        _albums[i] = album.copyWith(shelfIndex: pos.$1, slotIndex: pos.$2);
        occupied.add('${pos.$1}:${pos.$2}');
        changed = true;
      }
    }
    return changed;
  }

  Set<String> _occupiedKeys() {
    final keys = <String>{};
    for (final a in _albums) {
      if (a.shelfIndex != null && a.slotIndex != null) {
        keys.add('${a.shelfIndex}:${a.slotIndex}');
      }
    }
    for (final d in _decors) {
      keys.add('${d.shelfIndex}:${d.slotIndex}');
    }
    return keys;
  }

  (int, int) _findFirstFreeSlot([Set<String>? precomputed]) {
    final occupied = precomputed ?? _occupiedKeys();
    for (var shelf = 0; shelf < 50; shelf++) {
      for (var slot = 0; slot < slotsPerShelf; slot++) {
        if (!occupied.contains('$shelf:$slot')) {
          return (shelf, slot);
        }
      }
    }
    return (0, 0);
  }

  Album? albumAt(int shelfIndex, int slotIndex) {
    for (final album in _albums) {
      if (album.shelfIndex == shelfIndex && album.slotIndex == slotIndex) {
        return album;
      }
    }
    return null;
  }

  ShelfDecorItem? decorAt(int shelfIndex, int slotIndex) {
    for (final decor in _decors) {
      if (decor.shelfIndex == shelfIndex && decor.slotIndex == slotIndex) {
        return decor;
      }
    }
    return null;
  }

  Future<void> addDecor(
    ShelfDecorType type, {
    int? shelfIndex,
    int? slotIndex,
  }) async {
    final occupied = _occupiedKeys();
    int targetShelf;
    int targetSlot;

    if (shelfIndex != null &&
        slotIndex != null &&
        !occupied.contains('$shelfIndex:$slotIndex')) {
      targetShelf = shelfIndex;
      targetSlot = slotIndex;
    } else {
      final free = _findFirstFreeSlot(occupied);
      targetShelf = free.$1;
      targetSlot = free.$2;
    }

    final decor = ShelfDecorItem(
      id: _uuid.v4(),
      type: type,
      shelfIndex: targetShelf,
      slotIndex: targetSlot,
    );
    _decors = [..._decors, decor];
    notifyListeners();
    await _storage.saveDecors(_decors);
  }

  Future<void> updateDecorType(String decorId, ShelfDecorType type) async {
    final idx = _decors.indexWhere((d) => d.id == decorId);
    if (idx == -1) return;
    _decors[idx] = _decors[idx].copyWith(type: type);
    notifyListeners();
    await _storage.saveDecors(_decors);
  }

  Future<void> removeDecor(String decorId) async {
    _decors.removeWhere((d) => d.id == decorId);
    notifyListeners();
    await _storage.saveDecors(_decors);
  }

  Future<void> moveItemToSlot({
    required String itemId,
    required bool isAlbum,
    required int targetShelf,
    required int targetSlot,
  }) async {
    if (targetShelf < 0 || targetSlot < 0 || targetSlot >= slotsPerShelf) {
      return;
    }

    int? sourceShelf;
    int? sourceSlot;
    int sourceIdx = -1;

    if (isAlbum) {
      sourceIdx = _albums.indexWhere((a) => a.id == itemId);
      if (sourceIdx == -1) return;
      sourceShelf = _albums[sourceIdx].shelfIndex;
      sourceSlot = _albums[sourceIdx].slotIndex;
    } else {
      sourceIdx = _decors.indexWhere((d) => d.id == itemId);
      if (sourceIdx == -1) return;
      sourceShelf = _decors[sourceIdx].shelfIndex;
      sourceSlot = _decors[sourceIdx].slotIndex;
    }

    if (sourceShelf == targetShelf && sourceSlot == targetSlot) return;

    // Hedef yuvada başka bir albüm veya dekor varsa yer değiştir
    final existingAlbumIdx = _albums.indexWhere(
      (a) => a.shelfIndex == targetShelf && a.slotIndex == targetSlot,
    );
    final existingDecorIdx = _decors.indexWhere(
      (d) => d.shelfIndex == targetShelf && d.slotIndex == targetSlot,
    );

    if (isAlbum) {
      _albums[sourceIdx] = _albums[sourceIdx].copyWith(
        shelfIndex: targetShelf,
        slotIndex: targetSlot,
      );
    } else {
      _decors[sourceIdx] = _decors[sourceIdx].copyWith(
        shelfIndex: targetShelf,
        slotIndex: targetSlot,
      );
    }

    if (existingAlbumIdx != -1 &&
        !(isAlbum && existingAlbumIdx == sourceIdx) &&
        sourceShelf != null &&
        sourceSlot != null) {
      _albums[existingAlbumIdx] = _albums[existingAlbumIdx].copyWith(
        shelfIndex: sourceShelf,
        slotIndex: sourceSlot,
      );
    }
    if (existingDecorIdx != -1 &&
        !(!isAlbum && existingDecorIdx == sourceIdx) &&
        sourceShelf != null &&
        sourceSlot != null) {
      _decors[existingDecorIdx] = _decors[existingDecorIdx].copyWith(
        shelfIndex: sourceShelf,
        slotIndex: sourceSlot,
      );
    }

    notifyListeners();
    await Future.wait([
      _storage.saveAlbums(_albums),
      _storage.saveDecors(_decors),
    ]);
  }

  Album? albumById(String albumId) {
    for (final album in _albums) {
      if (album.id == albumId) return album;
    }
    return null;
  }

  Future<Album> createAlbum({
    required String title,
    String subtitle = '',
    AlbumThemeStyle themeStyle = AlbumThemeStyle.polaroid,
    XFile? coverPhotoFile,
    String? spineSticker,
    int? shelfIndex,
    int? slotIndex,
  }) async {
    final now = DateTime.now();
    final savedCoverPath = coverPhotoFile != null
        ? await _storage.persistPhoto(coverPhotoFile)
        : null;

    final occupied = _occupiedKeys();
    int targetShelf;
    int targetSlot;
    if (shelfIndex != null &&
        slotIndex != null &&
        !occupied.contains('$shelfIndex:$slotIndex')) {
      targetShelf = shelfIndex;
      targetSlot = slotIndex;
    } else {
      final free = _findFirstFreeSlot(occupied);
      targetShelf = free.$1;
      targetSlot = free.$2;
    }

    final album = Album(
      id: _uuid.v4(),
      title: title.trim().isEmpty ? 'Yeni Albüm' : title.trim(),
      subtitle: subtitle.trim(),
      customCoverPhotoPath: savedCoverPath,
      spineSticker: spineSticker,
      themeStyle: themeStyle,
      shelfIndex: targetShelf,
      slotIndex: targetSlot,
      pages: [
        AlbumPage(
          id: _uuid.v4(),
          title: '',
          note: '',
          date: now,
          layout: PageLayout.duo,
        ),
      ],
      createdAt: now,
      updatedAt: now,
    );

    _albums = [album, ..._albums];
    notifyListeners();
    await _storage.saveAlbums(_albums);
    return album;
  }

  Future<void> updateAlbumMeta(
    String albumId, {
    String? title,
    String? subtitle,
    AlbumThemeStyle? themeStyle,
    XFile? coverPhotoFile,
    bool removeCoverPhoto = false,
    String? spineSticker,
    bool clearSpineSticker = false,
  }) async {
    final index = _albums.indexWhere((a) => a.id == albumId);
    if (index == -1) return;

    final current = _albums[index];
    String? nextCoverPath;
    if (coverPhotoFile != null) {
      nextCoverPath = await _storage.persistPhoto(coverPhotoFile);
      if (current.customCoverPhotoPath != null) {
        await _storage.deletePhotoFile(current.customCoverPhotoPath!);
      }
    } else if (removeCoverPhoto && current.customCoverPhotoPath != null) {
      await _storage.deletePhotoFile(current.customCoverPhotoPath!);
    }

    final updated = current.copyWith(
      title: title != null && title.trim().isNotEmpty
          ? title.trim()
          : current.title,
      subtitle: subtitle?.trim() ?? current.subtitle,
      customCoverPhotoPath: nextCoverPath,
      clearCustomCoverPhoto: removeCoverPhoto && coverPhotoFile == null,
      spineSticker: spineSticker,
      clearSpineSticker: clearSpineSticker,
      themeStyle: themeStyle ?? current.themeStyle,
      updatedAt: DateTime.now(),
    );

    _albums[index] = updated;
    notifyListeners();
    await _storage.saveAlbums(_albums);
  }

  Future<void> deleteAlbum(String albumId) async {
    final index = _albums.indexWhere((a) => a.id == albumId);
    if (index == -1) return;

    final target = _albums[index];
    _albums.removeAt(index);
    notifyListeners();
    await _storage.saveAlbums(_albums);

    if (target.customCoverPhotoPath != null) {
      await _storage.deletePhotoFile(target.customCoverPhotoPath!);
    }
    for (final page in target.pages) {
      for (final path in page.photoPaths) {
        await _storage.deletePhotoFile(path);
      }
    }
  }

  Future<AlbumPage?> addPage(
    String albumId, {
    PageLayout layout = PageLayout.duo,
  }) async {
    final index = _albums.indexWhere((a) => a.id == albumId);
    if (index == -1) return null;

    final album = _albums[index];
    final now = DateTime.now();
    final newPage = AlbumPage(
      id: _uuid.v4(),
      title: '',
      note: '',
      date: now,
      layout: layout,
    );

    final updatedPages = [...album.pages, newPage];
    _albums[index] = album.copyWith(
      pages: updatedPages,
      updatedAt: now,
    );
    notifyListeners();
    await _storage.saveAlbums(_albums);
    return newPage;
  }

  Future<bool> deletePage(String albumId, String pageId) async {
    final index = _albums.indexWhere((a) => a.id == albumId);
    if (index == -1) return false;

    final album = _albums[index];
    if (album.pages.length <= 1) {
      return false;
    }

    final pageIndex = album.pages.indexWhere((p) => p.id == pageId);
    if (pageIndex == -1) return false;

    final removed = album.pages[pageIndex];
    final updatedPages = List<AlbumPage>.from(album.pages)..removeAt(pageIndex);

    _albums[index] = album.copyWith(
      pages: updatedPages,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    await _storage.saveAlbums(_albums);

    for (final path in removed.photoPaths) {
      await _storage.deletePhotoFile(path);
    }
    return true;
  }

  Future<void> updatePage(String albumId, AlbumPage updatedPage) async {
    final index = _albums.indexWhere((a) => a.id == albumId);
    if (index == -1) return;

    final album = _albums[index];
    final pageIndex = album.pages.indexWhere((p) => p.id == updatedPage.id);
    if (pageIndex == -1) return;

    final updatedPages = List<AlbumPage>.from(album.pages);
    updatedPages[pageIndex] = updatedPage;

    _albums[index] = album.copyWith(
      pages: updatedPages,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    await _storage.saveAlbums(_albums);
  }

  Future<void> _editPage(
    String albumId,
    String pageId,
    AlbumPage Function(AlbumPage page) edit,
  ) async {
    final page =
        albumById(albumId)?.pages.where((p) => p.id == pageId).firstOrNull;
    if (page == null) return;
    await updatePage(albumId, edit(page));
  }

  /// Yazıyı sayfanın güncel haline işler; aynı anda değişen fotoğraf ya da
  /// çıkartmaların üzerine yazmaz.
  Future<void> updatePageText(
    String albumId,
    String pageId, {
    required String title,
    required String note,
  }) =>
      _editPage(albumId, pageId, (p) => p.copyWith(title: title, note: note));

  Future<void> updatePageDate(String albumId, String pageId, DateTime date) =>
      _editPage(albumId, pageId, (p) => p.copyWith(date: date));

  Future<void> addSticker(String albumId, String pageId, String art) {
    return _editPage(albumId, pageId, (p) {
      // Üst üste binmesinler diye her yeni çıkartma biraz kayar.
      final step = p.stickers.length % 5;
      return p.copyWith(
        stickers: [
          ...p.stickers,
          PlacedSticker(
            id: _uuid.v4(),
            art: art,
            x: 0.42 + step * 0.06,
            y: 0.40 + step * 0.05,
          ),
        ],
      );
    });
  }

  /// Çıkartmayı günceller ve en üste alır.
  Future<void> updateSticker(
    String albumId,
    String pageId,
    PlacedSticker sticker,
  ) =>
      _editPage(albumId, pageId, (p) {
        if (!p.stickers.any((s) => s.id == sticker.id)) return p;
        return p.copyWith(
          stickers: [
            ...p.stickers.where((s) => s.id != sticker.id),
            sticker,
          ],
        );
      });

  Future<void> removeSticker(String albumId, String pageId, String stickerId) =>
      _editPage(
        albumId,
        pageId,
        (p) => p.copyWith(
          stickers: p.stickers.where((s) => s.id != stickerId).toList(),
        ),
      );

  /// Fotoğrafı [slot] yuvasına koyar; yuva doluysa eskisinin yerini alır.
  Future<void> setPagePhoto(
    String albumId,
    String pageId,
    int slot,
    XFile pickedFile,
  ) async {
    final savedPath = await _storage.persistPhoto(pickedFile);
    String? replaced;
    var placed = false;
    await _editPage(albumId, pageId, (p) {
      placed = true;
      replaced = p.photoAt(slot);
      return p.withPhoto(slot, savedPath);
    });
    if (!placed) await _storage.deletePhotoFile(savedPath);
    if (replaced != null) await _storage.deletePhotoFile(replaced!);
  }

  Future<void> removePagePhoto(String albumId, String pageId, int slot) async {
    String? removed;
    await _editPage(albumId, pageId, (p) {
      removed = p.photoAt(slot);
      return p.withPhoto(slot, null);
    });
    if (removed != null) await _storage.deletePhotoFile(removed!);
  }

  /// Seçilen fotoğrafları [startPage] sayfasından başlayarak boş yuvalara
  /// dağıtır, yer kalmayınca yeni sayfa açar. Son dolan sayfanın sırasını döner.
  Future<int> addPhotosInBulk(
    String albumId,
    int startPage,
    List<XFile> files,
  ) async {
    var lastPage = startPage;
    var pageIndex = startPage;
    for (final file in files) {
      while (true) {
        final pages = albumById(albumId)?.pages;
        if (pages == null) return lastPage;
        if (pageIndex >= pages.length) {
          await addPage(albumId);
          continue;
        }
        final slot = pages[pageIndex].firstEmptySlot;
        if (slot == null) {
          pageIndex++;
          continue;
        }
        await setPagePhoto(albumId, pages[pageIndex].id, slot, file);
        lastPage = pageIndex;
        break;
      }
    }
    return lastPage;
  }
}
