import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/album_models.dart';
import '../theme/album_themes.dart';
import 'album_photo_image.dart';
import 'sticker_art.dart';

const _gold = Color(0xFFE7CFA4);
const _coverPhotoSize = 900;
const _coverArtSize = 700;

/// Kitabın rafta görünen sırtı.
class BookSpine extends StatelessWidget {
  const BookSpine({super.key, required this.album});

  final Album album;

  /// Kalınlık sayfa sayısıyla artar, boy albüme göre hafifçe değişir.
  static Size sizeOf(Album album, double slotWidth) {
    final width = math.min(slotWidth - 2, 46.0 + album.pages.length * 1.5);
    return Size(width, 178.0 + album.id.hashCode % 4 * 7);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AlbumThemes.paletteFor(album.themeStyle);
    final base = palette.bookCoverColor;
    final band = Container(
      height: 2,
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: _gold.withValues(alpha: 0.7),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(5),
          bottom: Radius.circular(2),
        ),
        gradient: LinearGradient(
          stops: const [0, 0.12, 0.38, 0.8, 1],
          colors: [
            Color.lerp(base, Colors.black, 0.45)!,
            base,
            Color.lerp(base, Colors.white, 0.16)!,
            base,
            Color.lerp(base, Colors.black, 0.5)!,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x73000000),
            blurRadius: 7,
            offset: Offset(3, 2),
          ),
          BoxShadow(
            color: Color(0x990A0401),
            blurRadius: 4,
            spreadRadius: -1,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 9),
          Container(
            width: 37,
            height: 37,
            foregroundDecoration: BoxDecoration(
              border: Border.all(color: _gold, width: 1.5),
              borderRadius: BorderRadius.circular(3),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: _CoverPicture(album: album, maxSize: 160),
            ),
          ),
          band,
          Expanded(
            child: RotatedBox(
              quarterTurns: 3,
              child: Center(
                child: Text(
                  album.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFFFF4DD),
                    fontSize: 13,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Playfair',
                  ),
                ),
              ),
            ),
          ),
          band,
          if (album.spineSticker case final sticker?)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: StickerArt(sticker, size: 28),
            )
          else
            const SizedBox(height: 6),
        ],
      ),
    );
  }
}

/// Kitap öne gelmeden kapak görselini hazırlar.
Future<void> precacheBookCover(BuildContext context, Album album) {
  final photo = album.coverPhotoPath;
  return precacheImage(
    photo != null
        ? albumPhotoProvider(photo, maxSize: _coverPhotoSize)
        : ResizeImage(
            AssetImage(
              AlbumThemes.paletteFor(album.themeStyle).defaultCoverAsset,
            ),
            width: _coverArtSize,
          ),
    context,
    onError: (_, __) {},
  );
}

class _CoverPicture extends StatelessWidget {
  const _CoverPicture({required this.album, required this.maxSize});

  final Album album;
  final int maxSize;

  @override
  Widget build(BuildContext context) {
    final photo = album.coverPhotoPath;
    if (photo != null) return AlbumPhotoImage(source: photo, maxSize: maxSize);
    return Image.asset(
      AlbumThemes.paletteFor(album.themeStyle).defaultCoverAsset,
      fit: BoxFit.cover,
      cacheWidth: maxSize,
    );
  }
}

/// Kitabın ön kapağı.
class BookFrontCover extends StatelessWidget {
  const BookFrontCover({super.key, required this.album});

  final Album album;

  static const radius = BorderRadius.horizontal(
    left: Radius.circular(3),
    right: Radius.circular(10),
  );

  @override
  Widget build(BuildContext context) {
    final palette = AlbumThemes.paletteFor(album.themeStyle);
    return ClipRRect(
      borderRadius: radius,
      child: ColoredBox(
        color: palette.bookCoverColor,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (album.coverPhotoPath == null)
              _CoverPicture(album: album, maxSize: _coverArtSize),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 18, 18, 18),
              child: album.coverPhotoPath == null
                  ? Center(child: _titlePlate(palette))
                  : _photoCover(),
            ),
            // Kapağın katlandığı cilt oluğu.
            const Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: 18,
                height: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      stops: [0, 0.55, 0.75, 0.88, 1],
                      colors: [
                        Color(0x40000000),
                        Color(0x0F000000),
                        Color(0x66000000),
                        Color(0x2BFFFFFF),
                        Color(0x00FFFFFF),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _titlePlate(AlbumStylePalette palette) {
    return Container(
      padding: const EdgeInsets.all(4),
      color: palette.pageColor,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: palette.bookCoverColor),
        ),
        child: _title(palette.textColor, 21),
      ),
    );
  }

  Widget _photoCover() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.all(color: _gold, width: 2),
            ),
            child: _CoverPicture(album: album, maxSize: _coverPhotoSize),
          ),
        ),
        const SizedBox(height: 14),
        _title(const Color(0xFFFFF4DD), 20),
      ],
    );
  }

  Widget _title(Color color, double size) => Text(
        album.title,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontSize: size,
          height: 1.2,
          fontWeight: FontWeight.w700,
          fontFamily: 'Playfair',
        ),
      );
}

/// Sırtı ve ön kapağı ortak bir kenarı paylaşan, dikey ekseninde dönen kitap.
///
/// Orijin kitabın cilt kenarıdır (sırt solda, kapak sağda kalır). [turn] 0
/// iken sırt, 1 iken ön kapak bize bakar. [open] kapağı açar.
class Book3D extends StatelessWidget {
  const Book3D({
    super.key,
    required this.album,
    required this.turn,
    required this.open,
    required this.spineSize,
    required this.naturalSpineSize,
    required this.coverSize,
  });

  final Album album;
  final double turn;
  final double open;
  final Size spineSize;

  /// Sırtın raftaki boyu; yazıları bozulmasın diye bu boyda kurulup büyütülür.
  final Size naturalSpineSize;
  final Size coverSize;

  static Matrix4 _rotation(double angle) => Matrix4.identity()
    ..setEntry(3, 2, 0.0011)
    ..rotateY(angle);

  @override
  Widget build(BuildContext context) {
    final palette = AlbumThemes.paletteFor(album.themeStyle);
    final angle = (1 - turn) * math.pi / 2;
    final swing = open * math.pi * 0.72;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (turn < 0.999)
          Positioned(
            left: -spineSize.width,
            top: 0,
            width: spineSize.width,
            height: spineSize.height,
            child: Transform(
              alignment: Alignment.centerRight,
              transform: _rotation(math.pi / 2 - angle),
              child: FittedBox(
                child: SizedBox.fromSize(
                  size: naturalSpineSize,
                  child: BookSpine(album: album),
                ),
              ),
            ),
          ),
        if (turn > 0.001) ...[
          _face(
            _rotation(-angle),
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 4),
              child: Transform.translate(
                offset: Offset(5 * (1 - open), 0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.pageColor,
                    borderRadius: BookFrontCover.radius,
                    border: Border.all(color: palette.borderColor),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x80000000),
                        blurRadius: 26,
                        offset: Offset(8, 14),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _face(
            _rotation(-angle + swing),
            // Doksan dereceyi geçince kapağın iç yüzü görünür.
            swing > math.pi / 2
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.paperEdgeColor,
                      borderRadius: BookFrontCover.radius,
                    ),
                  )
                : BookFrontCover(album: album),
          ),
        ],
      ],
    );
  }

  Widget _face(Matrix4 transform, Widget child) => Positioned(
        left: 0,
        top: 0,
        width: coverSize.width,
        height: coverSize.height,
        child: Transform(
          alignment: Alignment.centerLeft,
          transform: transform,
          child: child,
        ),
      );
}
