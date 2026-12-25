import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/album_models.dart';
import '../state/album_controller.dart';
import '../theme/album_themes.dart';
import '../utils/date_formatter.dart';
import 'photo_print.dart';
import 'sticker_layer.dart';
import 'sticker_picker.dart';

/// Kâğıda yazılmış gibi duran, çerçevesiz yazı alanı.
InputDecoration _bareInput({required String hintText, TextStyle? hintStyle}) =>
    InputDecoration(
      hintText: hintText,
      hintStyle: hintStyle,
      isCollapsed: true,
      filled: false,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
    );

enum BookPageSide { single, left, right }

BorderRadius bookPageRadius(BookPageSide side, double radius) {
  final outer = Radius.circular(radius);
  const bound = Radius.circular(2);
  return switch (side) {
    BookPageSide.left => BorderRadius.horizontal(left: outer),
    BookPageSide.right => BorderRadius.horizontal(right: outer),
    BookPageSide.single => BorderRadius.horizontal(left: bound, right: outer),
  };
}

/// Boş kâğıt: renk, cilt gölgesi ve dış kenar.
class BookPaper extends StatelessWidget {
  const BookPaper({
    super.key,
    required this.palette,
    required this.side,
    required this.child,
  });

  final AlbumStylePalette palette;
  final BookPageSide side;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final boundRight = side == BookPageSide.left;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.pageColor,
        borderRadius: bookPageRadius(side, palette.pageRadius),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: bookPageRadius(side, palette.pageRadius),
          gradient: LinearGradient(
            begin: boundRight ? Alignment.centerRight : Alignment.centerLeft,
            end: boundRight ? Alignment.centerLeft : Alignment.centerRight,
            stops: const [0, 0.03, 0.12, 0.97, 1],
            colors: const [
              Color(0x38000000),
              Color(0x17000000),
              Color(0x00000000),
              Color(0x00000000),
              Color(0x0D000000),
            ],
          ),
        ),
        child: child,
      ),
    );
  }
}

class AlbumPageCard extends StatefulWidget {
  const AlbumPageCard({
    super.key,
    required this.controller,
    required this.albumId,
    required this.page,
    required this.pageNumber,
    required this.palette,
    required this.side,
    required this.selectedSticker,
    required this.onOpenPhoto,
    required this.onDeletePage,
  });

  final AlbumController controller;
  final String albumId;
  final AlbumPage page;
  final int pageNumber;
  final AlbumStylePalette palette;
  final BookPageSide side;
  final ValueNotifier<String?> selectedSticker;
  final void Function(int slot, Offset globalPosition) onOpenPhoto;

  /// Tek sayfalık albümde `null`; son sayfa silinemez.
  final VoidCallback? onDeletePage;

  @override
  State<AlbumPageCard> createState() => _AlbumPageCardState();
}

class _AlbumPageCardState extends State<AlbumPageCard> {
  static const _maxNoteLines = 6;

  late final _title = TextEditingController(text: widget.page.title);
  late final _note = TextEditingController(text: widget.page.note);
  final _noteFocus = FocusNode();
  Timer? _saveTimer;
  bool _isPicking = false;
  late bool _noteOpen = widget.page.note.trim().isNotEmpty;

  AlbumStylePalette get _palette => widget.palette;

  @override
  void initState() {
    super.initState();
    _noteFocus.addListener(_onNoteFocus);
  }

  @override
  void dispose() {
    if (_saveTimer?.isActive ?? false) {
      _saveTimer!.cancel();
      // Ağaç sökülürken dinleyicileri uyarmak hata verir; hemen sonrasına bırak.
      scheduleMicrotask(_textSaver());
    }
    _title.dispose();
    _note.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  /// Boş bırakılan not alanı kendiliğinden kapanır.
  void _onNoteFocus() {
    if (!_noteFocus.hasFocus && _note.text.trim().isEmpty && _noteOpen) {
      setState(() => _noteOpen = false);
    }
  }

  VoidCallback _textSaver() {
    final controller = widget.controller;
    final albumId = widget.albumId;
    final pageId = widget.page.id;
    final title = _title.text;
    final note = _note.text;
    return () => controller.updatePageText(
          albumId,
          pageId,
          title: title,
          note: note,
        );
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 450), () => _textSaver()());
  }

  Future<void> _pickPhoto(int slot, ImageSource source) async {
    if (_isPicking) return;
    _isPicking = true;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 2048,
        maxHeight: 2048,
      );
      if (picked == null) return;
      await widget.controller
          .setPagePhoto(widget.albumId, widget.page.id, slot, picked);
    } catch (e) {
      debugPrint('Fotoğraf eklenemedi: $e');
      messenger.showSnackBar(
        const SnackBar(
          content:
              Text('Fotoğraf eklenemedi. İzinleri kontrol edip tekrar dene.'),
        ),
      );
    } finally {
      _isPicking = false;
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.page.date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      helpText: 'Anının tarihi',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
    );
    if (picked == null) return;
    await widget.controller
        .updatePageDate(widget.albumId, widget.page.id, picked);
  }

  Future<void> _addSticker() async {
    final art = await showStickerPicker(context);
    if (art == null) return;
    await widget.controller.addSticker(widget.albumId, widget.page.id, art);
    final page = widget.controller
        .albumById(widget.albumId)
        ?.pages
        .where((p) => p.id == widget.page.id)
        .firstOrNull;
    // Eklenen çıkartma hemen taşınabilsin.
    widget.selectedSticker.value = page?.stickers.lastOrNull?.id;
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    final boundRight = widget.side == BookPageSide.left;

    return BookPaper(
      palette: _palette,
      side: widget.side,
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              boundRight ? 16 : 22,
              12,
              boundRight ? 22 : 16,
              4,
            ),
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 10),
                _buildSlot(0),
                _buildNote(),
                _buildSlot(1),
                _buildFooter(),
              ],
            ),
          ),
          Positioned.fill(
            child: StickerLayer(
              stickers: page.stickers,
              selected: widget.selectedSticker,
              accent: _palette.accentColor,
              onChanged: (s) =>
                  widget.controller.updateSticker(widget.albumId, page.id, s),
              onRemove: (id) =>
                  widget.controller.removeSticker(widget.albumId, page.id, id),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => _scheduleSave(),
            style: TextStyle(
              fontSize: _palette.titleFont == 'Caveat' ? 26 : 20,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: _palette.textColor,
              fontFamily: _palette.titleFont,
            ),
            decoration: _bareInput(
              hintText: 'Başlık',
              hintStyle: TextStyle(
                color: _palette.mutedTextColor.withValues(alpha: 0.6),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        TextButton(
          onPressed: _pickDate,
          style: TextButton.styleFrom(
            foregroundColor: _palette.mutedTextColor,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(48, 40),
          ),
          child: Text(
            TurkishDateFormatter.fullDate(widget.page.date),
            style: const TextStyle(fontSize: 12.5),
          ),
        ),
      ],
    );
  }

  Widget _buildSlot(int slot) {
    final photo = widget.page.photoAt(slot);
    final otherFilled = widget.page.photoAt(1 - slot) != null;
    return Expanded(
      // Tek fotoğraf varken boş yuva küçülür, yer fotoğrafa kalır.
      flex: photo == null && otherFilled ? 3 : 10,
      child: photo != null
          ? PhotoPrint(
              source: photo,
              palette: _palette,
              onTapAt: (position) => widget.onOpenPhoto(slot, position),
            )
          : _EmptySlot(
              palette: _palette,
              onGallery: () => _pickPhoto(slot, ImageSource.gallery),
              onCamera: () => _pickPhoto(slot, ImageSource.camera),
            ),
    );
  }

  Widget _buildNote() {
    if (!_noteOpen) {
      return TextButton.icon(
        onPressed: () {
          setState(() => _noteOpen = true);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _noteFocus.requestFocus();
          });
        },
        style: TextButton.styleFrom(foregroundColor: _palette.mutedTextColor),
        icon: const Icon(Icons.edit_note_rounded, size: 20),
        label: const Text('Not ekle'),
      );
    }

    final style = TextStyle(
      fontSize: _palette.noteSize,
      height: 1.25,
      color: _palette.textColor,
      fontFamily: _palette.noteFont,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      child: LayoutBuilder(
        builder: (context, constraints) => TextField(
          controller: _note,
          focusNode: _noteFocus,
          minLines: 1,
          maxLines: _maxNoteLines,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: [
            VisualLineLimiter(
              maxLines: _maxNoteLines,
              style: DefaultTextStyle.of(context).style.merge(style),
              // İmlecin kapladığı pay düşülür.
              maxWidth: constraints.maxWidth - 3,
              textScaler: MediaQuery.textScalerOf(context),
            ),
          ],
          onChanged: (_) => _scheduleSave(),
          style: style,
          decoration: _bareInput(
            hintText: 'Bu anı nasıldı?',
            hintStyle: TextStyle(
              color: _palette.mutedTextColor.withValues(alpha: 0.7),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    final color = _palette.mutedTextColor;
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          IconButton(
            tooltip: 'Çıkartma ekle',
            color: _palette.accentColor,
            onPressed: _addSticker,
            icon: const Icon(Icons.local_florist_outlined, size: 21),
          ),
          Expanded(
            child: Text(
              '${widget.pageNumber}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontFamily: 'Playfair',
                color: color,
              ),
            ),
          ),
          if (widget.onDeletePage != null)
            IconButton(
              tooltip: 'Bu sayfayı sil',
              color: color,
              onPressed: widget.onDeletePage,
              icon: const Icon(Icons.delete_outline_rounded, size: 21),
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot({
    required this.palette,
    required this.onGallery,
    required this.onCamera,
  });

  final AlbumStylePalette palette;
  final VoidCallback onGallery;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(foregroundColor: palette.accentColor);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: CustomPaint(
        painter: _DashedBorder(palette.mutedTextColor.withValues(alpha: 0.45)),
        child: InkWell(
          onTap: onGallery,
          borderRadius: BorderRadius.circular(6),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    onPressed: onGallery,
                    style: style,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Fotoğraf ekle'),
                  ),
                  IconButton(
                    tooltip: 'Kamerayla çek',
                    onPressed: onCamera,
                    color: palette.accentColor,
                    icon: const Icon(Icons.photo_camera_outlined),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 5.5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorder old) => old.color != color;
}

/// Metni ekrandaki satır sayısıyla sınırlar. Uzun yapıştırmada hepsini
/// reddetmek yerine sığan kısmı alır.
class VisualLineLimiter extends TextInputFormatter {
  const VisualLineLimiter({
    required this.maxLines,
    required this.style,
    required this.maxWidth,
    this.textScaler = TextScaler.noScaling,
  });

  final int maxLines;
  final TextStyle style;
  final double maxWidth;
  final TextScaler textScaler;

  bool _fits(String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout(maxWidth: maxWidth);
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    return lines <= maxLines;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (maxWidth <= 0 ||
        newValue.text.length <= oldValue.text.length ||
        _fits(newValue.text)) {
      return newValue;
    }
    // Yalnızca sona yapılan eklemede kırpılır; ortadan yazarken mevcut metnin
    // sonu kaybolmasın.
    if (!newValue.text.startsWith(oldValue.text)) return oldValue;
    final added = newValue.text.substring(oldValue.text.length).characters;
    var low = 0;
    var high = added.length;
    while (low < high) {
      final middle = (low + high + 1) ~/ 2;
      if (_fits('${oldValue.text}${added.take(middle)}')) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    if (low == 0) return oldValue;
    final text = '${oldValue.text}${added.take(low)}';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
