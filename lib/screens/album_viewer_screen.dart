import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/album_models.dart';
import '../state/album_controller.dart';
import '../theme/album_themes.dart';
import '../widgets/album_page_card.dart';
import '../widgets/create_album_dialog.dart';
import '../widgets/page_turn.dart';
import '../widgets/photo_fullscreen_viewer.dart';

enum _MenuAction { bulkAdd, editCover }

class AlbumViewerScreen extends StatefulWidget {
  const AlbumViewerScreen({
    super.key,
    required this.controller,
    required this.albumId,
  });

  /// Bu genişlikten sonra kitap karşılıklı iki sayfa açılır.
  static const spreadBreakpoint = 860.0;

  final AlbumController controller;
  final String albumId;

  @override
  State<AlbumViewerScreen> createState() => _AlbumViewerScreenState();
}

class _AlbumViewerScreenState extends State<AlbumViewerScreen> {
  final _turner = PageTurnController();
  final _selectedSticker = ValueNotifier<String?>(null);

  /// Açık olan (geniş ekranda soldaki) sayfanın sırası.
  int _page = 0;
  double _keyboardLift = 0;
  bool _isAddingPhotos = false;

  AlbumController get _controller => widget.controller;

  @override
  void dispose() {
    _selectedSticker.dispose();
    super.dispose();
  }

  /// Yazarken ya da çıkartma seçiliyken boş yere dokunmak sayfayı çevirmez,
  /// önce o işi bitirir.
  bool _finishEditing() {
    final focus = FocusManager.instance.primaryFocus;
    final isTyping = focus?.context?.widget is EditableText;
    if (isTyping) focus!.unfocus();
    final hadSticker = _selectedSticker.value != null;
    _selectedSticker.value = null;
    return isTyping || hadSticker;
  }

  Future<void> _addPage(Album album, int perOpening) async {
    _finishEditing();
    final target = album.pages.length ~/ perOpening;
    await _controller.addPage(album.id);
    _turner.goTo(target);
  }

  Future<void> _bulkAdd(Album album, int perOpening) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final files = await ImagePicker().pickMultiImage(
        imageQuality: 90,
        maxWidth: 2048,
        maxHeight: 2048,
      );
      if (files.isEmpty || !mounted) return;
      setState(() => _isAddingPhotos = true);
      final last = await _controller.addPhotosInBulk(album.id, _page, files);
      messenger.showSnackBar(
        SnackBar(content: Text('${files.length} fotoğraf albüme eklendi.')),
      );
      _turner.goTo(last ~/ perOpening);
    } catch (e) {
      debugPrint('Toplu ekleme başarısız: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Fotoğrafların bir kısmı eklenemedi.')),
      );
    } finally {
      if (mounted) setState(() => _isAddingPhotos = false);
    }
  }

  Future<void> _openPhoto(AlbumPage page, int slot, Offset position) async {
    if (_finishEditing()) return;
    // Fotoğraf sayfayı kaplasa bile ekranın iki kenarı sayfa çevirir.
    final width = MediaQuery.sizeOf(context).width;
    if (position.dx < width * 0.16) return _turner.previous();
    if (position.dx > width * 0.84) return _turner.next();

    final action = await Navigator.of(context).push<PhotoAction>(
      MaterialPageRoute(
        builder: (_) => PhotoFullscreenViewer(
          source: page.photoAt(slot)!,
          caption: page.title,
        ),
      ),
    );
    switch (action) {
      case PhotoAction.remove:
        await _controller.removePagePhoto(widget.albumId, page.id, slot);
      case PhotoAction.replace:
        final picked = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          imageQuality: 90,
          maxWidth: 2048,
          maxHeight: 2048,
        );
        if (picked == null) return;
        await _controller.setPagePhoto(widget.albumId, page.id, slot, picked);
      case null:
        break;
    }
  }

  Future<void> _deletePage(AlbumPage page, int pageNumber) async {
    final name = page.title.trim().isEmpty
        ? '$pageNumber. sayfa'
        : '"${page.title.trim()}" sayfası';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sayfayı sil'),
        content: Text('$name, fotoğrafları ve notuyla birlikte silinsin mi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB3402E),
            ),
            child: const Text('Sayfayı sil'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await _controller.deletePage(widget.albumId, page.id);
    }
  }

  /// Klavye açılınca yazılan alan görünür kalacak kadar kitabı yukarı kaydırır.
  void _followKeyboard(double inset, double screenHeight) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final focus = FocusManager.instance.primaryFocus;
      var lift = 0.0;
      if (inset > 0 && focus?.context?.widget is EditableText) {
        final bottom = focus!.rect.bottom + _keyboardLift;
        lift = math.max(0, bottom + 24 - (screenHeight - inset));
      }
      if ((lift - _keyboardLift).abs() > 1) {
        setState(() => _keyboardLift = lift);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final album = _controller.albumById(widget.albumId);
        if (album == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Bu albüm artık yok.')),
          );
        }
        final screen = MediaQuery.sizeOf(context);
        final isSpread = screen.width >= AlbumViewerScreen.spreadBreakpoint;
        final perOpening = isSpread ? 2 : 1;
        _page = _page.clamp(0, album.pages.length - 1);
        _followKeyboard(MediaQuery.viewInsetsOf(context).bottom, screen.height);

        return _buildScreen(album, isSpread, perOpening);
      },
    );
  }

  Widget _buildScreen(Album album, bool isSpread, int perOpening) {
    final palette = AlbumThemes.paletteFor(album.themeStyle);
    final opening = _page ~/ perOpening;

    return Scaffold(
      backgroundColor: palette.canvasColor,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: palette.canvasColor,
        foregroundColor: palette.textColor,
        title: Text(
          album.title,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: palette.titleFont == 'Caveat' ? 28 : 21,
            fontWeight: FontWeight.w700,
            fontFamily: palette.titleFont,
          ),
        ),
        actions: [
          _buildStyleMenu(album),
          PopupMenuButton<_MenuAction>(
            tooltip: 'Diğer',
            onSelected: (action) => switch (action) {
              _MenuAction.bulkAdd => _bulkAdd(album, perOpening),
              _MenuAction.editCover =>
                showEditAlbumSheet(context, _controller, album),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: _MenuAction.bulkAdd,
                child: ListTile(
                  leading: Icon(Icons.photo_library_outlined),
                  title: Text('Toplu fotoğraf ekle'),
                ),
              ),
              PopupMenuItem(
                value: _MenuAction.editCover,
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Kapağı düzenle'),
                ),
              ),
            ],
          ),
        ],
        bottom: _isAddingPhotos
            ? const PreferredSize(
                preferredSize: Size.fromHeight(3),
                child: LinearProgressIndicator(minHeight: 3),
              )
            : null,
      ),
      body: AnimatedSlide(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        offset: Offset(0, -_keyboardLift / MediaQuery.sizeOf(context).height),
        child: LayoutBuilder(
          builder: (context, constraints) =>
              _buildBook(album, palette, isSpread, opening, constraints),
        ),
      ),
      bottomNavigationBar: _BottomBar(
        palette: palette,
        label: _pageLabel(album.pages.length, isSpread),
        onPrevious: opening > 0 ? _turner.previous : null,
        onNext: (opening + 1) * perOpening < album.pages.length
            ? _turner.next
            : null,
        onAddPage: () => _addPage(album, perOpening),
      ),
    );
  }

  Widget _buildBook(
    Album album,
    AlbumStylePalette palette,
    bool isSpread,
    int opening,
    BoxConstraints constraints,
  ) {
    final maxWidth = isSpread ? 1120.0 : 540.0;
    final side = math.max(10.0, (constraints.maxWidth - maxWidth) / 2);
    final book = EdgeInsets.fromLTRB(side, 6, side, 14);
    const cover = EdgeInsets.fromLTRB(9, 8, 11, 10);

    return PageTurnView(
      controller: _turner,
      pageCount: album.pages.length,
      isSpread: isSpread,
      opening: opening,
      paperColor: palette.pageColor,
      padding: isSpread
          ? book + const EdgeInsets.fromLTRB(13, 10, 13, 12)
          : book + cover,
      frame: Padding(
        padding: book,
        child: _BookCoverBacking(palette: palette, isSpread: isSpread),
      ),
      onTapBeforeTurn: _finishEditing,
      onOpeningChanged: (next) {
        _finishEditing();
        setState(() => _page = next * (isSpread ? 2 : 1));
      },
      pageId: (i) => album.pages[i].id,
      pageBuilder: (context, i) {
        final pageSide = !isSpread
            ? BookPageSide.single
            : (i.isEven ? BookPageSide.left : BookPageSide.right);
        if (i >= album.pages.length) {
          return BookPaper(
            palette: palette,
            side: pageSide,
            child: Center(
              child: TextButton.icon(
                onPressed: () => _controller.addPage(album.id),
                style: TextButton.styleFrom(
                  foregroundColor: palette.accentColor,
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Sayfa ekle'),
              ),
            ),
          );
        }
        final page = album.pages[i];
        return AlbumPageCard(
          key: ValueKey(page.id),
          controller: _controller,
          albumId: album.id,
          page: page,
          pageNumber: i + 1,
          palette: palette,
          side: pageSide,
          selectedSticker: _selectedSticker,
          onOpenPhoto: (slot, position) => _openPhoto(page, slot, position),
          onDeletePage:
              album.pages.length > 1 ? () => _deletePage(page, i + 1) : null,
        );
      },
    );
  }

  String _pageLabel(int total, bool isSpread) {
    final first = _page + 1;
    if (isSpread && first < total) return '$first–${first + 1} / $total';
    return '$first / $total';
  }

  Widget _buildStyleMenu(Album album) {
    return PopupMenuButton<AlbumThemeStyle>(
      tooltip: 'Albüm tarzı',
      icon: const Icon(Icons.palette_outlined),
      initialValue: album.themeStyle,
      onSelected: (style) =>
          _controller.updateAlbumMeta(album.id, themeStyle: style),
      itemBuilder: (_) => [
        for (final style in AlbumThemeStyle.values)
          PopupMenuItem(
            value: style,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 9,
                  backgroundColor: AlbumThemes.paletteFor(style).bookCoverColor,
                ),
                const SizedBox(width: 12),
                Text(style.label),
              ],
            ),
          ),
      ],
    );
  }
}

/// Sayfaların arkasında kalan sert kapak ve üst üste duran yaprak kenarları.
class _BookCoverBacking extends StatelessWidget {
  const _BookCoverBacking({required this.palette, required this.isSpread});

  final AlbumStylePalette palette;
  final bool isSpread;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.bookCoverColor,
        borderRadius: BorderRadius.circular(9),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(isSpread ? 7 : 9, 8, 5, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (isSpread) _pageEdges(6) else const SizedBox.shrink(),
            _pageEdges(6),
          ],
        ),
      ),
    );
  }

  Widget _pageEdges(double width) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        gradient: LinearGradient(
          tileMode: TileMode.repeated,
          end: const Alignment(-0.34, 0),
          colors: [palette.paperEdgeColor, palette.borderColor],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.palette,
    required this.label,
    required this.onPrevious,
    required this.onNext,
    required this.onAddPage,
  });

  final AlbumStylePalette palette;
  final String label;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onAddPage;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 12, 10),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Önceki sayfa',
              color: palette.textColor,
              onPressed: onPrevious,
              icon: const Icon(Icons.chevron_left_rounded, size: 28),
            ),
            Text(
              label,
              style: TextStyle(
                color: palette.textColor,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            IconButton(
              tooltip: 'Sonraki sayfa',
              color: palette.textColor,
              onPressed: onNext,
              icon: const Icon(Icons.chevron_right_rounded, size: 28),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: onAddPage,
              style: FilledButton.styleFrom(
                backgroundColor: palette.accentColor,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('Yeni sayfa'),
            ),
          ],
        ),
      ),
    );
  }
}
