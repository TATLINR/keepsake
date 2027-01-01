enum AlbumThemeStyle {
  polaroid('Polaroid', 'Sıcak klasik albüm ve fotoğraf çerçeveleri'),
  minimal('Minimalist', 'Temiz, modern dergi düzeni'),
  scrapbook('Anı Defteri', 'Bant detayları ve samimi not defteri havası');

  const AlbumThemeStyle(this.label, this.description);

  final String label;
  final String description;

  static AlbumThemeStyle fromName(String? value) {
    return AlbumThemeStyle.values.firstWhere(
      (style) => style.name == value,
      orElse: () => AlbumThemeStyle.polaroid,
    );
  }
}

enum PageLayout {
  single('Tek Fotoğraf', 1),
  duo('İkili', 2),
  collage('Kolaj (4\'lü)', 4);

  const PageLayout(this.label, this.maxPhotos);

  final String label;
  final int maxPhotos;

  static PageLayout fromName(String? value) {
    return PageLayout.values.firstWhere(
      (layout) => layout.name == value,
      orElse: () => PageLayout.single,
    );
  }
}

/// Sayfaya serbestçe yerleştirilen çıkartma.
///
/// [x] ve [y] sayfanın genişlik/yüksekliğine oranlı merkez konumudur; böylece
/// telefonda ve geniş ekranda aynı yerde durur.
class PlacedSticker {
  const PlacedSticker({
    required this.id,
    required this.art,
    required this.x,
    required this.y,
    this.scale = 1,
    this.rotation = 0,
  });

  final String id;

  /// Emoji ya da `assets/...` yolu.
  final String art;
  final double x;
  final double y;
  final double scale;
  final double rotation;

  PlacedSticker copyWith({
    double? x,
    double? y,
    double? scale,
    double? rotation,
  }) {
    return PlacedSticker(
      id: id,
      art: art,
      x: x ?? this.x,
      y: y ?? this.y,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'art': art,
        'x': x,
        'y': y,
        'scale': scale,
        'rotation': rotation,
      };

  factory PlacedSticker.fromJson(Map<String, dynamic> json) {
    double read(String key, double fallback) =>
        (json[key] as num?)?.toDouble() ?? fallback;
    return PlacedSticker(
      id: json['id'] as String? ?? '',
      art: json['art'] as String? ?? '',
      x: read('x', 0.5),
      y: read('y', 0.5),
      scale: read('scale', 1),
      rotation: read('rotation', 0),
    );
  }

  /// Eski sürümde çıkartmalar sayfa altında sıralı emojilerdi.
  static List<PlacedSticker> fromLegacy(List<String> emojis) {
    return [
      for (var i = 0; i < emojis.length; i++)
        PlacedSticker(
          id: 'legacy-$i',
          art: emojis[i],
          x: (i + 1) / (emojis.length + 1),
          y: 0.93,
          scale: 0.5,
        ),
    ];
  }
}

class AlbumPage {
  const AlbumPage({
    required this.id,
    this.title = '',
    this.note = '',
    this.photoPaths = const [],
    this.stickers = const [],
    required this.date,
    this.layout = PageLayout.single,
  });

  final String id;
  final String title;
  final String note;

  /// Yuva sırasıyla fotoğraflar; boş yuva `''` olarak tutulur.
  final List<String> photoPaths;
  final List<PlacedSticker> stickers;
  final DateTime date;
  final PageLayout layout;

  static const int slotCount = 2;

  String? photoAt(int slot) {
    if (slot >= photoPaths.length || photoPaths[slot].isEmpty) return null;
    return photoPaths[slot];
  }

  int get photoCount => photoPaths.where((path) => path.isNotEmpty).length;

  int? get firstEmptySlot {
    for (var i = 0; i < slotCount; i++) {
      if (photoAt(i) == null) return i;
    }
    return null;
  }

  /// [slot] yuvasını değiştirir; `null` yuvayı boşaltır, diğeri yerinde kalır.
  AlbumPage withPhoto(int slot, String? path) {
    final next = [
      for (var i = 0; i < slotCount || i < photoPaths.length; i++)
        i == slot ? (path ?? '') : (photoAt(i) ?? ''),
    ];
    while (next.isNotEmpty && next.last.isEmpty) {
      next.removeLast();
    }
    return copyWith(photoPaths: next);
  }

  AlbumPage copyWith({
    String? id,
    String? title,
    String? note,
    List<String>? photoPaths,
    List<PlacedSticker>? stickers,
    DateTime? date,
    PageLayout? layout,
  }) {
    return AlbumPage(
      id: id ?? this.id,
      title: title ?? this.title,
      note: note ?? this.note,
      photoPaths: photoPaths ?? this.photoPaths,
      stickers: stickers ?? this.stickers,
      date: date ?? this.date,
      layout: layout ?? this.layout,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'note': note,
      'photoPaths': photoPaths,
      'placedStickers': stickers.map((s) => s.toJson()).toList(),
      'date': date.toIso8601String(),
      'layout': layout.name,
    };
  }

  factory AlbumPage.fromJson(Map<String, dynamic> json) {
    final rawPaths = json['photoPaths'];
    final paths =
        rawPaths is List ? rawPaths.whereType<String>().toList() : <String>[];
    final rawPlaced = json['placedStickers'];
    final rawLegacy = json['stickers'];
    final stickers = rawPlaced is List
        ? rawPlaced
            .whereType<Map<String, dynamic>>()
            .map(PlacedSticker.fromJson)
            .toList()
        : PlacedSticker.fromLegacy(
            rawLegacy is List ? rawLegacy.whereType<String>().toList() : [],
          );

    return AlbumPage(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      note: json['note'] as String? ?? '',
      photoPaths: paths,
      stickers: stickers,
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      layout: PageLayout.fromName(json['layout'] as String?),
    );
  }
}

enum ShelfDecorType {
  pottedPlant('Saksı Çiçeği', 'assets/decors/decor_plant.png'),
  candle('Mum', 'assets/decors/decor_candle.png'),
  vintageClock('Masa Saati', 'assets/decors/decor_clock.png'),
  coffeeMug('Kahve Kupası', 'assets/decors/decor_mug.png'),
  globe('Mini Küre', 'assets/decors/decor_globe.png'),
  catFigurine('Kedi Figürü', 'assets/decors/decor_cat.png'),
  teddyBear('Ayıcık', 'assets/decors/decor_teddy.png'),
  teaGlass('Çay Bardağı', 'assets/decors/decor_tea.png'),
  galataTower('Galata Kulesi', 'assets/decors/decor_galata.png'),
  tram('Nostaljik Tramvay', 'assets/decors/decor_tram.png'),
  pumpkin('Balkabağı', 'assets/decors/decor_pumpkin.png'),
  christmasTree('Yılbaşı Ağacı', 'assets/stickers/winter-02.webp');

  const ShelfDecorType(this.label, this.asset);

  final String label;
  final String asset;

  static ShelfDecorType? tryFromName(String? value) {
    for (final type in ShelfDecorType.values) {
      if (type.name == value) return type;
    }
    return null;
  }

  static ShelfDecorType fromName(String? value) {
    return tryFromName(value) ?? ShelfDecorType.pottedPlant;
  }
}

class ShelfDecorItem {
  const ShelfDecorItem({
    required this.id,
    required this.type,
    required this.shelfIndex,
    required this.slotIndex,
  });

  final String id;
  final ShelfDecorType type;
  final int shelfIndex;
  final int slotIndex;

  ShelfDecorItem copyWith({
    String? id,
    ShelfDecorType? type,
    int? shelfIndex,
    int? slotIndex,
  }) {
    return ShelfDecorItem(
      id: id ?? this.id,
      type: type ?? this.type,
      shelfIndex: shelfIndex ?? this.shelfIndex,
      slotIndex: slotIndex ?? this.slotIndex,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'shelfIndex': shelfIndex,
      'slotIndex': slotIndex,
    };
  }

  factory ShelfDecorItem.fromJson(Map<String, dynamic> json) {
    final type = ShelfDecorType.tryFromName(json['type'] as String?);
    if (type == null) {
      throw const FormatException('Kaldırılmış dekor türü');
    }
    return ShelfDecorItem(
      id: json['id'] as String? ?? '',
      type: type,
      shelfIndex: (json['shelfIndex'] as num?)?.toInt() ?? 0,
      slotIndex: (json['slotIndex'] as num?)?.toInt() ?? 0,
    );
  }
}

class Album {
  const Album({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.customCoverPhotoPath,
    this.spineSticker,
    this.themeStyle = AlbumThemeStyle.polaroid,
    this.shelfIndex,
    this.slotIndex,
    required this.pages,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String subtitle;
  final String? customCoverPhotoPath;
  final String? spineSticker;
  final AlbumThemeStyle themeStyle;
  final int? shelfIndex;
  final int? slotIndex;
  final List<AlbumPage> pages;
  final DateTime createdAt;
  final DateTime updatedAt;

  String? get coverPhotoPath {
    if (customCoverPhotoPath != null && customCoverPhotoPath!.isNotEmpty) {
      return customCoverPhotoPath;
    }
    return null;
  }

  int get totalPhotoCount {
    return pages.fold<int>(0, (sum, page) => sum + page.photoCount);
  }

  Album copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? customCoverPhotoPath,
    bool clearCustomCoverPhoto = false,
    String? spineSticker,
    bool clearSpineSticker = false,
    AlbumThemeStyle? themeStyle,
    int? shelfIndex,
    int? slotIndex,
    List<AlbumPage>? pages,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Album(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      customCoverPhotoPath: clearCustomCoverPhoto
          ? null
          : (customCoverPhotoPath ?? this.customCoverPhotoPath),
      spineSticker:
          clearSpineSticker ? null : (spineSticker ?? this.spineSticker),
      themeStyle: themeStyle ?? this.themeStyle,
      shelfIndex: shelfIndex ?? this.shelfIndex,
      slotIndex: slotIndex ?? this.slotIndex,
      pages: pages ?? List<AlbumPage>.from(this.pages),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'customCoverPhotoPath': customCoverPhotoPath,
      'spineSticker': spineSticker,
      'themeStyle': themeStyle.name,
      'shelfIndex': shelfIndex,
      'slotIndex': slotIndex,
      'pages': pages.map((page) => page.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Album.fromJson(Map<String, dynamic> json) {
    final rawPages = json['pages'];
    final parsedPages = rawPages is List
        ? rawPages
            .whereType<Map<String, dynamic>>()
            .map(AlbumPage.fromJson)
            .toList()
        : <AlbumPage>[];

    final createdAt =
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now();
    final updatedAt =
        DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? createdAt;

    return Album(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Adsız Albüm',
      subtitle: json['subtitle'] as String? ?? '',
      customCoverPhotoPath: json['customCoverPhotoPath'] as String?,
      spineSticker: json['spineSticker'] as String?,
      themeStyle: AlbumThemeStyle.fromName(json['themeStyle'] as String?),
      shelfIndex: (json['shelfIndex'] as num?)?.toInt(),
      slotIndex: (json['slotIndex'] as num?)?.toInt(),
      pages: parsedPages,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
