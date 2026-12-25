import 'package:flutter/material.dart';

import '../models/album_models.dart';

class AlbumStylePalette {
  const AlbumStylePalette({
    required this.canvasColor,
    required this.pageColor,
    required this.photoFrameColor,
    required this.accentColor,
    required this.textColor,
    required this.mutedTextColor,
    required this.borderColor,
    required this.tapeColor,
    required this.bookCoverColor,
    required this.spineColor,
    required this.ribbonColor,
    required this.paperEdgeColor,
    required this.defaultCoverAsset,
    required this.pageRadius,
    required this.photoRadius,
    required this.showWashiTape,
    required this.printBorder,
    required this.printTilt,
    required this.titleFont,
    required this.noteFont,
    required this.noteSize,
  });

  final Color canvasColor;
  final Color pageColor;
  final Color photoFrameColor;
  final Color accentColor;
  final Color textColor;
  final Color mutedTextColor;
  final Color borderColor;
  final Color tapeColor;
  final Color bookCoverColor;
  final Color spineColor;
  final Color ribbonColor;
  final Color paperEdgeColor;
  final String defaultCoverAsset;
  final double pageRadius;
  final double photoRadius;
  final bool showWashiTape;

  /// Fotoğraf baskısının beyaz kenarı ve en çok ne kadar eğik duracağı.
  final EdgeInsets printBorder;
  final double printTilt;
  final String? titleFont;
  final String? noteFont;
  final double noteSize;
}

class AlbumThemes {
  static AlbumStylePalette paletteFor(AlbumThemeStyle style) {
    switch (style) {
      case AlbumThemeStyle.polaroid:
        return const AlbumStylePalette(
          canvasColor: Color(0xFFE9DFD1),
          pageColor: Color(0xFFFFFCF6),
          photoFrameColor: Color(0xFFFFFFFF),
          accentColor: Color(0xFFA9553E),
          textColor: Color(0xFF2D231D),
          mutedTextColor: Color(0xFF7B6A5E),
          borderColor: Color(0xFFE0D2BF),
          tapeColor: Color(0xFFD9B99B),
          bookCoverColor: Color(0xFF6B3F2E),
          spineColor: Color(0xFF4F2C1F),
          ribbonColor: Color(0xFFB5513A),
          paperEdgeColor: Color(0xFFECE2D2),
          defaultCoverAsset: 'assets/covers/cover_burgundy.jpg',
          pageRadius: 8,
          photoRadius: 4,
          showWashiTape: false,
          printBorder: EdgeInsets.fromLTRB(8, 8, 8, 24),
          printTilt: 0.018,
          titleFont: 'Playfair',
          noteFont: 'Caveat',
          noteSize: 21,
        );
      case AlbumThemeStyle.minimal:
        return const AlbumStylePalette(
          canvasColor: Color(0xFFECEEF1),
          pageColor: Color(0xFFFFFFFF),
          photoFrameColor: Color(0xFFF4F5F7),
          accentColor: Color(0xFF23272E),
          textColor: Color(0xFF181B20),
          mutedTextColor: Color(0xFF6C727D),
          borderColor: Color(0xFFE2E4E9),
          tapeColor: Color(0xFFCFD3DA),
          bookCoverColor: Color(0xFF2B3038),
          spineColor: Color(0xFF1B1F25),
          ribbonColor: Color(0xFF4B5563),
          paperEdgeColor: Color(0xFFE7E9ED),
          defaultCoverAsset: 'assets/covers/cover_night.jpg',
          pageRadius: 6,
          photoRadius: 8,
          showWashiTape: false,
          printBorder: EdgeInsets.zero,
          printTilt: 0,
          titleFont: null,
          noteFont: null,
          noteSize: 14.5,
        );
      case AlbumThemeStyle.scrapbook:
        return const AlbumStylePalette(
          canvasColor: Color(0xFFE5D7C3),
          pageColor: Color(0xFFFCF6E8),
          photoFrameColor: Color(0xFFFFFBF2),
          accentColor: Color(0xFF5A7B60),
          textColor: Color(0xFF332A22),
          mutedTextColor: Color(0xFF7A6D5E),
          borderColor: Color(0xFFD9C7AE),
          tapeColor: Color(0xB3A9C49C),
          bookCoverColor: Color(0xFF4B624E),
          spineColor: Color(0xFF354738),
          ribbonColor: Color(0xFFC27C4E),
          paperEdgeColor: Color(0xFFE8DAC4),
          defaultCoverAsset: 'assets/covers/cover_botanical.jpg',
          pageRadius: 8,
          photoRadius: 6,
          showWashiTape: true,
          printBorder: EdgeInsets.all(7),
          printTilt: 0.03,
          titleFont: 'Caveat',
          noteFont: 'Caveat',
          noteSize: 21,
        );
    }
  }

  static ThemeData buildAppTheme() {
    const seed = Color(0xFFA9553E);
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        surface: const Color(0xFFFBF8F3),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      popupMenuTheme: const PopupMenuThemeData(color: Color(0xFFFBF8F3)),
      dialogTheme: const DialogThemeData(backgroundColor: Color(0xFFFBF8F3)),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFFFBF8F3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      scaffoldBackgroundColor: const Color(0xFFE9DFD1),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFE9DFD1),
        foregroundColor: Color(0xFF2D231D),
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFFFFCF6),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0D2BF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0D2BF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: seed, width: 1.5),
        ),
      ),
    );
  }
}
