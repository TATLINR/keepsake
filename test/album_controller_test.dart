import 'dart:convert';

import 'package:ani_albumu/services/album_storage_service.dart';
import 'package:ani_albumu/state/album_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dosya sistemine dokunmadan fotoğraf adresi üretir.
class _FakeStorage extends AlbumStorageService {
  final deleted = <String>[];

  @override
  Future<String> persistPhoto(XFile pickedFile) async =>
      'saved/${pickedFile.path}';

  @override
  Future<void> deletePhotoFile(String photoPath) async =>
      deleted.add(photoPath);
}

const _key = 'ani_albumu_albums_v1';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeStorage storage;
  late AlbumController controller;

  Future<void> start([Map<String, Object> saved = const {}]) async {
    SharedPreferences.setMockInitialValues(saved);
    storage = _FakeStorage();
    controller = AlbumController(storageService: storage);
    await controller.initialize();
  }

  test('bozuk bir albüm diğerlerini götürmez, ham veri yedeklenir', () async {
    final raw = jsonEncode([
      {
        'id': 'iyi',
        'title': 'Tatil',
        'pages': [
          {'id': 'p1', 'date': '2026-01-01'},
        ],
      },
      {'id': 42, 'title': 'Bozuk'},
    ]);
    await start({_key: raw});
    expect(controller.albums.single.title, 'Tatil');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('${_key}_yedek'), raw);
  });

  test('okunamayan kayıt örnek albümle ezilmeden önce yedeklenir', () async {
    await start({_key: '[{"id": "yarım'});
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('${_key}_yedek'), '[{"id": "yarım');
    expect(controller.albums, hasLength(1));
  });

  test('toplu ekleme boş yuvaları doldurur, gerekince sayfa açar', () async {
    await start();
    final id = controller.albums.single.id;
    final last = await controller.addPhotosInBulk(
      id,
      0,
      [for (var i = 0; i < 5; i++) XFile('$i.jpg')],
    );
    final pages = controller.albumById(id)!.pages;
    expect(last, 2);
    expect(pages.map((p) => p.photoCount), [2, 2, 1]);
    expect(pages[1].photoAt(0), 'saved/2.jpg');
  });

  test('fotoğraf değişince eski dosya silinir', () async {
    await start();
    final album = controller.albums.single;
    final page = album.pages.single.id;
    await controller.setPagePhoto(album.id, page, 1, XFile('eski.jpg'));
    await controller.setPagePhoto(album.id, page, 1, XFile('yeni.jpg'));
    expect(storage.deleted, ['saved/eski.jpg']);
    expect(
      controller.albums.single.pages.single.photoPaths,
      ['', 'saved/yeni.jpg'],
    );
  });

  test('yazı kaydı aynı anda eklenen çıkartmayı silmez', () async {
    await start();
    final album = controller.albums.single;
    final page = album.pages.single.id;
    await controller.addSticker(album.id, page, '🌸');
    await controller.updatePageText(album.id, page, title: 'A', note: 'B');
    final saved = controller.albums.single.pages.single;
    expect(saved.stickers.single.art, '🌸');
    expect(saved.note, 'B');
  });

  test('dolu yere taşınan albüm oradakiyle yer değiştirir', () async {
    await start();
    final first = controller.albums.single;
    final second = await controller.createAlbum(title: 'İkinci');
    await controller.moveItemToSlot(
      itemId: first.id,
      isAlbum: true,
      targetShelf: second.shelfIndex!,
      targetSlot: second.slotIndex!,
    );
    expect(controller.albumAt(0, 1)!.id, first.id);
    expect(controller.albumAt(0, 0)!.id, second.id);
  });
}
