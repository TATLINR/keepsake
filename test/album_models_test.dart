import 'package:ani_albumu/models/album_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Album & AlbumPage JSON serileştirme', () {
    test('Album JSON dönüşümünde tüm alanları korur', () {
      final createdAt = DateTime(2026, 7, 15, 10, 30);
      final pageDate = DateTime(2026, 7, 14);
      final album = Album(
        id: 'album-1',
        title: 'Yaz Tatili',
        subtitle: 'Kaş & Fethiye',
        themeStyle: AlbumThemeStyle.scrapbook,
        createdAt: createdAt,
        updatedAt: createdAt,
        pages: [
          AlbumPage(
            id: 'page-1',
            title: 'Gün Batımı',
            note: 'Harika bir akşamdı.',
            photoPaths: const [
              '/docs/album_photos/a.jpg',
              '/docs/album_photos/b.jpg'
            ],
            date: pageDate,
            layout: PageLayout.duo,
          ),
        ],
      );

      final restored = Album.fromJson(album.toJson());

      expect(restored.id, album.id);
      expect(restored.title, album.title);
      expect(restored.subtitle, album.subtitle);
      expect(restored.themeStyle, AlbumThemeStyle.scrapbook);
      expect(restored.pages.length, 1);
      expect(restored.pages.first.title, 'Gün Batımı');
      expect(restored.pages.first.note, 'Harika bir akşamdı.');
      expect(restored.pages.first.photoPaths.length, 2);
      expect(restored.pages.first.layout, PageLayout.duo);
      expect(restored.coverPhotoPath, isNull);
      expect(restored.totalPhotoCount, 2);
    });

    test('eski sürümün emoji çıkartmaları sayfaya taşınır', () {
      final page = AlbumPage.fromJson({
        'id': 'p',
        'stickers': ['🌸', '⭐'],
        'date': '2026-12-21T00:00:00.000',
      });
      expect(page.stickers.map((s) => s.art), ['🌸', '⭐']);
      expect(page.stickers.first.x, lessThan(page.stickers.last.x));
      final again = AlbumPage.fromJson(page.toJson());
      expect(again.stickers.length, 2);
    });

    test('üstteki fotoğraf kaldırılınca alttaki yerinde kalır', () {
      final page = AlbumPage(
        id: 'p',
        date: DateTime(2026),
        photoPaths: const ['a', 'b'],
      ).withPhoto(0, null);
      expect(page.photoAt(0), isNull);
      expect(page.photoAt(1), 'b');
      expect(page.photoCount, 1);
      expect(page.firstEmptySlot, 0);
    });
  });
}
