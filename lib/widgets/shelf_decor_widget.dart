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

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          if (showShelfShadow)
            Positioned(
              bottom: 0,
              child: Container(
                width: width * 0.72,
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.42),
                      blurRadius: 7,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ),
          Positioned.fill(
            bottom: 2,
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
