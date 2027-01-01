import 'package:flutter/material.dart';

import '../models/album_models.dart';

class ShelfDecorWidget extends StatelessWidget {
  const ShelfDecorWidget({
    super.key,
    required this.type,
    this.width = 66,
    this.height = 96,
    this.showShelfShadow = true,
  });

  final ShelfDecorType type;
  final double width;
  final double height;
  final bool showShelfShadow;

  /// Objeye göre raf yüzeyine değen taban genişliği oranı.
  double get _baseWidthFactor => switch (type) {
        ShelfDecorType.galataTower => 0.36,
        ShelfDecorType.globe => 0.54,
        ShelfDecorType.pottedPlant => 0.56,
        ShelfDecorType.vintageClock => 0.62,
        ShelfDecorType.honeyJar => 0.62,
        ShelfDecorType.snowGlobe => 0.64,
        ShelfDecorType.catFigurine => 0.64,
        ShelfDecorType.candle => 0.66,
        ShelfDecorType.pumpkin => 0.68,
        ShelfDecorType.christmasTree => 0.68,
        ShelfDecorType.teddyBear => 0.72,
        ShelfDecorType.coffeeMug => 0.78,
        ShelfDecorType.teaGlass => 0.78,
        ShelfDecorType.sleepyCat => 0.78,
        ShelfDecorType.tram => 0.86,
      };

  /// Yuvarlak tabanlı objelerin (tabak, ayak vb.) gölgeye tam oturması için ince kaydırma.
  double get _groundOffset => switch (type) {
        ShelfDecorType.coffeeMug ||
        ShelfDecorType.teaGlass ||
        ShelfDecorType.tram =>
          1.5,
        _ => 1.0,
      };

  @override
  Widget build(BuildContext context) {
    final baseW = width * _baseWidthFactor;

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          if (showShelfShadow) ...[
            // Raf yüzeyine yumuşak yayılan ortam gölgesi
            Positioned(
              bottom: -5,
              child: IgnorePointer(
                child: Container(
                  width: (baseW * 1.24).clamp(24.0, width * 1.05),
                  height: 12,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.elliptical(60, 14)),
                    gradient: RadialGradient(
                      colors: [
                        Color(0x88100602),
                        Color(0x42100602),
                        Color(0x00100602),
                      ],
                      stops: [0.0, 0.56, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            // Objenin ahşaba değdiği noktadaki keskin temas gölgesi (ambient occlusion)
            Positioned(
              bottom: -2,
              child: IgnorePointer(
                child: Container(
                  width: (baseW * 0.94).clamp(18.0, width * 0.92),
                  height: 5.5,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.elliptical(50, 8)),
                    gradient: RadialGradient(
                      colors: [
                        Color(0xCC090301),
                        Color(0x73090301),
                        Color(0x00090301),
                      ],
                      stops: [0.0, 0.62, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          ],
          Positioned.fill(
            bottom: -_groundOffset,
            child: Image.asset(
              type.asset,
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
              filterQuality: FilterQuality.high,
            ),
          ),
        ],
      ),
    );
  }
}
