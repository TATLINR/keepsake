import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/album_themes.dart';
import 'album_photo_image.dart';

/// Çerçevesi fotoğrafın kendi oranına oturan baskı; kırpma ve boşluk yok.
class PhotoPrint extends StatefulWidget {
  const PhotoPrint({
    super.key,
    required this.source,
    required this.palette,
    required this.onTapAt,
  });

  final String source;
  final AlbumStylePalette palette;
  final ValueChanged<Offset> onTapAt;

  @override
  State<PhotoPrint> createState() => _PhotoPrintState();
}

class _PhotoPrintState extends State<PhotoPrint> {
  /// Yeniden kurulan sayfalar oranı baştan beklemesin.
  static final Map<int, double> _knownRatios = {};

  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener(
    (info, _) {
      final ratio = info.image.width / info.image.height;
      info.dispose();
      if (_knownRatios[widget.source.hashCode] == ratio) return;
      _knownRatios[widget.source.hashCode] = ratio;
      if (mounted) setState(() {});
    },
    onError: (_, __) {},
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _listen();
  }

  @override
  void didUpdateWidget(covariant PhotoPrint old) {
    super.didUpdateWidget(old);
    if (old.source != widget.source) _listen();
  }

  void _listen() {
    final next = albumPhotoProvider(widget.source)
        .resolve(createLocalImageConfiguration(context));
    if (next.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = next..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final ratio = _knownRatios[widget.source.hashCode] ?? 4 / 3;
    final border = palette.printBorder;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Eğik duran baskının köşeleri yuvadan taşmasın.
        final maxW = constraints.maxWidth * 0.98 - border.horizontal;
        final maxH = constraints.maxHeight * 0.96 - border.vertical;
        if (maxW <= 0 || maxH <= 0) return const SizedBox.shrink();
        final width = math.min(maxW, maxH * ratio);
        final height = width / ratio;
        final sway = (widget.source.hashCode % 7 - 3) / 3;

        return Center(
          child: Transform.rotate(
            angle: sway * palette.printTilt,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                GestureDetector(
                  onTapUp: (d) => widget.onTapAt(d.globalPosition),
                  child: Container(
                    padding: border,
                    decoration: BoxDecoration(
                      color: palette.photoFrameColor,
                      borderRadius: BorderRadius.circular(palette.photoRadius),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x38000000),
                          blurRadius: 9,
                          offset: Offset(0, 4),
                        ),
                        BoxShadow(
                          color: Color(0x1F000000),
                          blurRadius: 2,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        border == EdgeInsets.zero ? palette.photoRadius : 1,
                      ),
                      child: SizedBox(
                        width: width,
                        height: height,
                        child: AlbumPhotoImage(source: widget.source),
                      ),
                    ),
                  ),
                ),
                if (palette.showWashiTape)
                  Positioned(
                    top: -9,
                    child: IgnorePointer(
                      child: Transform.rotate(
                        angle: -sway * 0.06 - 0.02,
                        child: Container(
                          width: 74,
                          height: 20,
                          color: palette.tapeColor,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
