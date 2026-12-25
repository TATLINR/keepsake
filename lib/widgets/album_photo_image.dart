import 'package:flutter/material.dart';

import '../services/photo_store.dart';

/// Kayıtlı fotoğrafı en fazla [maxSize] piksele küçülterek çözer. Telefon
/// fotoğrafları tam boyda ~12 MB bellek tuttuğu için sayfa çevirmeyi akıcı
/// tutan şey bu.
ImageProvider albumPhotoProvider(String source, {int maxSize = 1400}) {
  return ResizeImage(
    storedPhotoProvider(source),
    width: maxSize,
    height: maxSize,
    policy: ResizeImagePolicy.fit,
  );
}

class AlbumPhotoImage extends StatefulWidget {
  const AlbumPhotoImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.maxSize = 1400,
  });

  final String source;
  final BoxFit fit;
  final int maxSize;

  @override
  State<AlbumPhotoImage> createState() => _AlbumPhotoImageState();
}

class _AlbumPhotoImageState extends State<AlbumPhotoImage> {
  late ImageProvider _provider = _resolve();

  ImageProvider _resolve() =>
      albumPhotoProvider(widget.source, maxSize: widget.maxSize);

  @override
  void didUpdateWidget(covariant AlbumPhotoImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source ||
        oldWidget.maxSize != widget.maxSize) {
      _provider = _resolve();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Image(
      image: _provider,
      fit: widget.fit,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => const ColoredBox(
        color: Color(0x14000000),
        child: Center(
          child: Icon(Icons.broken_image_outlined, color: Color(0x66000000)),
        ),
      ),
    );
  }
}
