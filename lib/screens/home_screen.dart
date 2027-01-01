import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/album_models.dart';
import '../state/album_controller.dart';
import '../widgets/book_cover.dart';
import '../widgets/create_album_dialog.dart';
import '../widgets/shelf_decor_widget.dart';
import '../widgets/wood.dart';
import 'book_showcase.dart';

/// Raftaki bir albüm ya da dekor.
class _ShelfItem {
  const _ShelfItem(this.id, this.name, {required this.isAlbum});

  final String id;
  final String name;
  final bool isAlbum;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final AlbumController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();
  final _spineKeys = <String, GlobalKey>{};

  /// "Taşı" ile seçilmiş, yeni yerini bekleyen öğe.
  _ShelfItem? _moving;

  /// Öne alınan kitap; bu sırada raftaki yeri boş görünür.
  String? _takenAlbumId;

  AlbumController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.saveFailed.addListener(_onSaveFailed);
  }

  @override
  void dispose() {
    _controller.saveFailed.removeListener(_onSaveFailed);
    _scroll.dispose();
    super.dispose();
  }

  void _onSaveFailed() {
    if (!_controller.saveFailed.value || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Son değişiklik kaydedilemedi. Cihazda yer açıp tekrar dene.',
        ),
      ),
    );
  }

  Future<void> _showBook(Album album) async {
    final box =
        _spineKeys[album.id]?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || _takenAlbumId != null) return;
    // Çok beklemeden: hazır değilse kitap yine de gelsin.
    await precacheBookCover(context, album)
        .timeout(const Duration(milliseconds: 250), onTimeout: () {});
    if (!mounted || !box.attached || _takenAlbumId != null) return;
    final route = BookShowcaseRoute(
      controller: _controller,
      albumId: album.id,
      spineRect: box.localToGlobal(Offset.zero) & box.size,
    );
    setState(() => _takenAlbumId = album.id);
    route.completed.whenComplete(() {
      if (mounted) setState(() => _takenAlbumId = null);
    });
    final wantsMove = await Navigator.of(context).push(route);
    if ((wantsMove ?? false) && mounted) {
      setState(
        () => _moving = _ShelfItem(album.id, album.title, isAlbum: true),
      );
    }
  }

  Future<void> _createAlbum({int? shelf, int? slot}) async {
    final form = await showCreateAlbumSheet(context);
    if (form == null) return;
    final album = await _controller.createAlbum(
      title: form.title,
      themeStyle: form.themeStyle,
      coverPhotoFile: form.coverPhotoFile,
      spineSticker: form.spineSticker,
      shelfIndex: shelf,
      slotIndex: slot,
    );
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) await _showBook(album);
  }

  Future<void> _pickDecor({int? shelf, int? slot, ShelfDecorItem? edit}) async {
    final choice = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _DecorSheet(editing: edit),
    );
    switch (choice) {
      case final ShelfDecorType type when edit != null:
        await _controller.updateDecorType(edit.id, type);
      case final ShelfDecorType type:
        await _controller.addDecor(type, shelfIndex: shelf, slotIndex: slot);
      case _DecorAction.move:
        setState(
          () => _moving = _ShelfItem(edit!.id, edit.type.label, isAlbum: false),
        );
      case _DecorAction.remove:
        await _controller.removeDecor(edit!.id);
    }
  }

  Future<void> _fillSlot(int shelf, int slot) async {
    final wantsAlbum = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.menu_book_rounded),
              title: const Text('Buraya albüm koy'),
              onTap: () => Navigator.of(context).pop(true),
            ),
            ListTile(
              leading: const Icon(Icons.local_florist_outlined),
              title: const Text('Buraya dekor koy'),
              onTap: () => Navigator.of(context).pop(false),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (wantsAlbum == null) return;
    wantsAlbum
        ? await _createAlbum(shelf: shelf, slot: slot)
        : await _pickDecor(shelf: shelf, slot: slot);
  }

  void _place(_ShelfItem item, int shelf, int slot) {
    HapticFeedback.lightImpact();
    _controller.moveItemToSlot(
      itemId: item.id,
      isAlbum: item.isAlbum,
      targetShelf: shelf,
      targetSlot: slot,
    );
    if (_moving != null) setState(() => _moving = null);
  }

  /// Sürüklenen kitap ekranın kenarına yaklaşınca kitaplığı kaydırır.
  void _scrollNearEdges(DragUpdateDetails details) {
    final height = MediaQuery.sizeOf(context).height;
    final y = details.globalPosition.dy;
    final push = y < 150 ? -12.0 : (y > height - 110 ? 12.0 : 0.0);
    if (push == 0 || !_scroll.hasClients) return;
    _scroll.jumpTo(
      (_scroll.offset + push).clamp(0, _scroll.position.maxScrollExtent),
    );
  }

  @override
  Widget build(BuildContext context) {
    const cream = Color(0xFFFFF4DD);
    final moving = _moving;

    return Scaffold(
      backgroundColor: const Color(0xFF24160D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF3A2416),
        foregroundColor: cream,
        scrolledUnderElevation: 0,
        title: moving == null
            ? const Text(
                'Keepsake',
                style: TextStyle(
                  fontFamily: 'Playfair',
                  fontWeight: FontWeight.w700,
                  fontSize: 24,
                ),
              )
            : Text(
                '${moving.name} nereye?',
                style: const TextStyle(fontSize: 18),
              ),
        actions: [
          if (moving != null)
            TextButton(
              onPressed: () => setState(() => _moving = null),
              style: TextButton.styleFrom(foregroundColor: cream),
              child: const Text('Vazgeç'),
            )
          else
            TextButton.icon(
              onPressed: _pickDecor,
              style: TextButton.styleFrom(foregroundColor: cream),
              icon: const Icon(Icons.local_florist_outlined, size: 20),
              label: const Text('Dekor'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => LayoutBuilder(builder: _buildCabinet),
      ),
      floatingActionButton: moving != null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: const Color(0xFFEBCB93),
              foregroundColor: const Color(0xFF3A2416),
              onPressed: _createAlbum,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Yeni albüm'),
            ),
    );
  }

  Widget _buildCabinet(BuildContext context, BoxConstraints constraints) {
    _spineKeys.removeWhere((id, _) => _controller.albumById(id) == null);
    // Kitaplık ekranı her zaman sonuna kadar doldurur.
    final shelves = math.max(
      _controller.shelfCount,
      (constraints.maxHeight / _Shelf.height).ceil(),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: WoodPanel(
          color: const Color(0xFF7D5033),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11),
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.only(bottom: 84),
              itemExtent: _Shelf.height,
              itemCount: shelves,
              itemBuilder: (context, shelf) => _Shelf(
                slots: [
                  for (var slot = 0;
                      slot < AlbumController.slotsPerShelf;
                      slot++)
                    _buildSlot(shelf, slot),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlot(int shelf, int slot) {
    final album = _controller.albumAt(shelf, slot);
    final decor = _controller.decorAt(shelf, slot);
    final moving = _moving;

    return DragTarget<_ShelfItem>(
      onAcceptWithDetails: (details) => _place(details.data, shelf, slot),
      builder: (context, hovering, _) => LayoutBuilder(
        builder: (context, constraints) {
          final Widget content;
          final VoidCallback onTap;
          if (album != null) {
            final size = BookSpine.sizeOf(album, constraints.maxWidth);
            final spine = SizedBox.fromSize(
              size: size,
              child: BookSpine(album: album),
            );
            onTap = () => _showBook(album);
            content = Opacity(
              opacity: album.id == _takenAlbumId ? 0 : 1,
              child: _draggable(
                _ShelfItem(album.id, album.title, isAlbum: true),
                KeyedSubtree(
                  key: _spineKeys.putIfAbsent(album.id, GlobalKey.new),
                  child: spine,
                ),
                spine,
              ),
            );
          } else if (decor != null) {
            final art = ShelfDecorWidget(
              type: decor.type,
              width: constraints.maxWidth - 2,
              height: 116,
            );
            onTap = () => _pickDecor(edit: decor);
            content = _draggable(
              _ShelfItem(decor.id, decor.type.label, isAlbum: false),
              art,
              art,
            );
          } else {
            onTap = () => _fillSlot(shelf, slot);
            content = const SizedBox.expand();
          }

          return Semantics(
            button: true,
            label: album?.title ?? decor?.type.label ?? 'Boş yer',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: moving != null ? () => _place(moving, shelf, slot) : onTap,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                  color: hovering.isNotEmpty
                      ? const Color(0x66EBCB93)
                      : (moving != null ? const Color(0x26EBCB93) : null),
                  border: moving != null || hovering.isNotEmpty
                      ? Border.all(color: const Color(0x99EBCB93))
                      : null,
                ),
                child: Align(alignment: Alignment.bottomCenter, child: content),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Kısa basılı tutunca sürüklenir; böylece kitapların üstünden de
  /// kaydırılabilir.
  Widget _draggable(_ShelfItem item, Widget child, Widget feedback) {
    if (_moving != null) {
      return Opacity(opacity: _moving!.id == item.id ? 0.4 : 1, child: child);
    }
    return LongPressDraggable<_ShelfItem>(
      data: item,
      delay: const Duration(milliseconds: 200),
      onDragUpdate: _scrollNearEdges,
      feedback: Material(
        type: MaterialType.transparency,
        child: Transform.rotate(
          angle: -0.05,
          child: Transform.scale(scale: 1.08, child: feedback),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.2, child: child),
      child: child,
    );
  }
}

class _Shelf extends StatelessWidget {
  const _Shelf({required this.slots});

  static const height = 240.0;
  static const _board = 16.0;
  static const _deck = 24.0;

  final List<Widget> slots;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. Arka ceviz dolap yüzeyi
        const Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: _board + _deck,
          child: WoodPanel(
            color: Color(0xFF633E26),
            child: DecoratedBox(
              // Üst raftan düşen gölge ve arka köşeye doğru koyulaşan iç yüzey.
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.18, 0.72, 1],
                  colors: [
                    Color(0xB3000000),
                    Color(0x36000000),
                    Color(0x12000000),
                    Color(0x73000000),
                  ],
                ),
              ),
              child: SizedBox.expand(),
            ),
          ),
        ),
        // 2. Kitapların ve dekorların üzerine oturduğu yatay 3D ahşap raf yüzeyi
        const Positioned(
          left: 0,
          right: 0,
          bottom: _board,
          height: _deck,
          child: WoodPanel(
            color: Color(0xFF8C5B39),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Color(0x99160903), width: 1.5),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.35, 0.85, 1],
                  colors: [
                    Color(0x781A0B04),
                    Color(0x241A0B04),
                    Color(0x18FFE5BE),
                    Color(0x40FFE5BE),
                  ],
                ),
              ),
              child: SizedBox.expand(),
            ),
          ),
        ),
        // 3. Rafın ön kenar çıtası
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: _board,
          child: WoodPanel(
            color: Color(0xFF9F6840),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.16, 0.28, 1],
                  colors: [
                    Color(0x78FFE6C2),
                    Color(0x38FFE6C2),
                    Color(0x00000000),
                    Color(0x88000000),
                  ],
                ),
              ),
              child: SizedBox.expand(),
            ),
          ),
        ),
        // 4. Kitaplar ve 3D dekorlar raf tablasının tam üzerine oturur
        Positioned.fill(
          left: 8,
          top: 12,
          right: 8,
          bottom: _board + 7,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final slot in slots) Expanded(child: slot)],
          ),
        ),
      ],
    );
  }
}

enum _DecorAction { move, remove }

class _DecorSheet extends StatelessWidget {
  const _DecorSheet({this.editing});

  final ShelfDecorItem? editing;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.65,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      editing?.type.label ?? 'Rafa dekor koy',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Playfair',
                      ),
                    ),
                  ),
                  if (editing != null) ...[
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).pop(_DecorAction.move),
                      child: const Text('Taşı'),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).pop(_DecorAction.remove),
                      child: const Text('Kaldır'),
                    ),
                  ],
                ],
              ),
            ),
            Flexible(
              child: GridView.extent(
                shrinkWrap: true,
                maxCrossAxisExtent: 124,
                childAspectRatio: 0.86,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                children: [
                  for (final type in ShelfDecorType.values)
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).pop(type),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            Expanded(
                              child: Image.asset(
                                type.asset,
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              type.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: editing?.type == type
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
