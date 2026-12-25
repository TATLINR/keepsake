import 'package:flutter/material.dart';

/// Çıkartmanın kendisi: emoji ya da paketle gelen görsel.
class StickerArt extends StatelessWidget {
  const StickerArt(this.art, {super.key, required this.size});

  final String art;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: art.startsWith('assets/')
          ? Image.asset(
              art,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            )
          : FittedBox(child: Text(art, style: const TextStyle(fontSize: 40))),
    );
  }
}
