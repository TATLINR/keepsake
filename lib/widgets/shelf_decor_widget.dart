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
        ShelfDecorType.catFigurine => 0.64,
        ShelfDecorType.candle => 0.66,
        ShelfDecorType.pumpkin => 0.68,
        ShelfDecorType.christmasTree => 0.68,
        ShelfDecorType.teddyBear => 0.72,
        ShelfDecorType.coffeeMug => 0.78,
        ShelfDecorType.teaGlass => 0.78,
        ShelfDecorType.tram => 0.86,
      };

  /// Yuvarlak tabanlı objelerin (tabak, ray vb.) gölgeye tam oturması için ince kaydırma.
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
            // Raf yüzeyine taban boyunca yumuşak yayılan geniş oval gölge
            Positioned(
              bottom: -3,
              child: IgnorePointer(
                child: Container(
                  width: (baseW * 0.96).clamp(18.0, width * 0.9),
                  height: 6,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x700A0401),
                        blurRadius: 9,
                        spreadRadius: 1,
                        offset: Offset(0, 1),
                      ),
                      BoxShadow(
                        color: Color(0xA6080301),
                        blurRadius: 3.5,
                        spreadRadius: -0.5,
                        offset: Offset(0, 0.5),
                      ),
                    ],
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
