import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../models/album_models.dart';
import '../state/album_controller.dart';
import '../theme/album_themes.dart';
import '../utils/date_formatter.dart';
import '../widgets/book_cover.dart';
import '../widgets/create_album_dialog.dart';
import 'album_viewer_screen.dart';

/// Kitabı raftaki yerinden alıp ortaya getirir. "Taşı" seçilirse `true` döner.
class BookShowcaseRoute extends PageRouteBuilder<bool> {
  BookShowcaseRoute({
    required AlbumController controller,
    required String albumId,
    required Rect spineRect,
  }) : super(
          opaque: false,
          barrierDismissible: true,
          barrierLabel: 'Kapat',
          transitionDuration: const Duration(milliseconds: 680),
          reverseTransitionDuration: const Duration(milliseconds: 420),
          pageBuilder: (_, animation, __) => _BookShowcase(
            controller: controller,
            albumId: albumId,
            spineRect: spineRect,
            flight: animation,
          ),
        );
}

class _BookShowcase extends StatefulWidget {
  const _BookShowcase({
    required this.controller,
    required this.albumId,
    required this.spineRect,
    required this.flight,
  });

  final AlbumController controller;
  final String albumId;
  final Rect spineRect;
  final Animation<double> flight;

  @override
  State<_BookShowcase> createState() => _BookShowcaseState();
}

class _BookShowcaseState extends State<_BookShowcase>
    with SingleTickerProviderStateMixin {
  late final _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  Future<void> _openBook() async {
    if (_open.isAnimating || _open.isCompleted) return;
    await _open.forward();
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, __, ___) => AlbumViewerScreen(
          controller: widget.controller,
          albumId: widget.albumId,
        ),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  Future<void> _delete(Album album) async {
    final navigator = Navigator.of(context);
    final photos = album.totalPhotoCount;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Albümü sil'),
        content: Text(
          '"${album.title}", ${album.pages.length} sayfası ve $photos '
          'fotoğrafıyla birlikte silinecek. Bu geri alınamaz.',
        ),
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
            child: const Text('Albümü sil'),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;
    navigator.pop();
    await widget.controller.deleteAlbum(album.id);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, widget.flight, _open]),
      builder: (context, _) {
        final album = widget.controller.albumById(widget.albumId);
        if (album == null) return const SizedBox.shrink();
        return Material(
          type: MaterialType.transparency,
          child: LayoutBuilder(
            builder: (context, constraints) =>
                _buildScene(context, album, constraints.biggest),
          ),
        );
      },
    );
  }

  Widget _buildScene(BuildContext context, Album album, Size screen) {
    const panelHeight = 196.0;
    final spine = widget.spineRect;
    final coverHeight = math.min(372.0, screen.height - panelHeight - 130);
    final cover = Size(coverHeight * 0.71, coverHeight);
    final shrink = spine.height / coverHeight;

    final t = widget.flight.value;
    final travel = Curves.easeInOutCubic.transform(t);
    // Kitap önce raftan çıkar, sonra bize döner.
    final turn =
        const Interval(0.28, 1, curve: Curves.easeInOutCubic).transform(t);
    final zoom = Curves.easeInOutCubic.transform(_open.value);

    final top = (screen.height - coverHeight - panelHeight - 24) / 2;
    final rest = Offset((screen.width - cover.width) / 2, top);
    final openScale = math.min(
      screen.height * 0.8 / coverHeight,
      screen.width >= AlbumViewerScreen.spreadBreakpoint
          ? 2.0
          : screen.width * 0.94 / cover.width,
    );
    final opened = Offset(
      screen.width >= AlbumViewerScreen.spreadBreakpoint
          ? screen.width / 2
          : (screen.width - cover.width * openScale) / 2,
      (screen.height - coverHeight * openScale) / 2,
    );
    final origin = Offset.lerp(
      Offset.lerp(spine.topRight, rest, travel),
      opened,
      zoom,
    )!;
    final scale = lerpDouble(lerpDouble(shrink, 1, travel), openScale, zoom)!;
    final panel = const Interval(0.62, 1, curve: Curves.easeOut).transform(t) *
        (1 - const Interval(0, 0.3).transform(_open.value));

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: 0.66 * travel),
            ),
          ),
        ),
        Positioned(
          left: origin.dx,
          top: origin.dy,
          width: cover.width,
          height: cover.height,
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.topLeft,
            child: GestureDetector(
              onTap: _openBook,
              child: Book3D(
                album: album,
                turn: turn,
                open: Curves.easeInOut.transform(_open.value),
                spineSize: Size(spine.width / shrink, coverHeight),
                naturalSpineSize: spine.size,
                coverSize: cover,
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: top + coverHeight + 24,
          child: IgnorePointer(
            ignoring: panel < 0.9,
            child: Opacity(
              opacity: panel,
              child: Center(child: _buildPanel(album)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPanel(Album album) {
    final palette = AlbumThemes.paletteFor(album.themeStyle);
    final photos = album.totalPhotoCount;
    const light = Color(0xFFFFF4DD);

    Widget action(IconData icon, String label, VoidCallback onTap) =>
        TextButton.icon(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: light,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          icon: Icon(icon, size: 19),
          label: Text(label, maxLines: 1, softWrap: false),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          [
            '${album.pages.length} sayfa',
            if (photos > 0) '$photos fotoğraf',
            TurkishDateFormatter.fullDate(album.updatedAt),
          ].join(', '),
          style: TextStyle(color: light.withValues(alpha: 0.8)),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _openBook,
          style: FilledButton.styleFrom(
            backgroundColor: light,
            foregroundColor: palette.bookCoverColor,
            minimumSize: const Size(220, 52),
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          icon: const Icon(Icons.auto_stories_rounded),
          label: const Text('Aç'),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            action(
              Icons.open_with_rounded,
              'Taşı',
              () => Navigator.of(context).pop(true),
            ),
            action(
              Icons.edit_outlined,
              'Kapak',
              () => showEditAlbumSheet(context, widget.controller, album),
            ),
            action(
              Icons.delete_outline_rounded,
              'Sil',
              () => _delete(album),
            ),
          ],
        ),
      ],
    );
  }
}
