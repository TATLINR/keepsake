import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../models/album_models.dart';
import 'sticker_art.dart';

/// Sayfanın üstündeki çıkartmalar.
///
/// Dokununca seçilir. Seçili çıkartma parmakla taşınır, iki parmakla ya da
/// köşesindeki tutamaçla büyütülüp döndürülür. Seçili olmayanlar kaydırmayı
/// yakalamaz, sayfa çevirme onların üstünden de çalışır.
class StickerLayer extends StatelessWidget {
  const StickerLayer({
    super.key,
    required this.stickers,
    required this.selected,
    required this.onChanged,
    required this.onRemove,
    required this.accent,
  });

  final List<PlacedSticker> stickers;
  final ValueNotifier<String?> selected;
  final ValueChanged<PlacedSticker> onChanged;
  final ValueChanged<String> onRemove;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => ValueListenableBuilder(
        valueListenable: selected,
        builder: (context, selectedId, _) => Stack(
          clipBehavior: Clip.none,
          children: [
            for (final sticker in stickers)
              _StickerItem(
                key: ValueKey(sticker.id),
                sticker: sticker,
                page: constraints.biggest,
                isSelected: sticker.id == selectedId,
                accent: accent,
                onSelect: () => selected.value = sticker.id,
                onChanged: onChanged,
                onRemove: () {
                  selected.value = null;
                  onRemove(sticker.id);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _StickerItem extends StatefulWidget {
  const _StickerItem({
    super.key,
    required this.sticker,
    required this.page,
    required this.isSelected,
    required this.accent,
    required this.onSelect,
    required this.onChanged,
    required this.onRemove,
  });

  final PlacedSticker sticker;
  final Size page;
  final bool isSelected;
  final Color accent;
  final VoidCallback onSelect;
  final ValueChanged<PlacedSticker> onChanged;
  final VoidCallback onRemove;

  @override
  State<_StickerItem> createState() => _StickerItemState();
}

class _StickerItemState extends State<_StickerItem> {
  static const _handle = 30.0;

  late PlacedSticker _live = widget.sticker;
  late PlacedSticker _start = widget.sticker;

  double get _baseSize => widget.page.shortestSide * 0.24;

  @override
  void didUpdateWidget(covariant _StickerItem old) {
    super.didUpdateWidget(old);
    if (old.sticker != widget.sticker) _live = widget.sticker;
  }

  void _update({double? x, double? y, double? scale, double? rotation}) {
    setState(() {
      _live = _live.copyWith(
        x: x?.clamp(0.02, 0.98),
        y: y?.clamp(0.02, 0.98),
        scale: scale?.clamp(0.35, 4.0),
        rotation: rotation,
      );
    });
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    _update(
      x: _live.x + d.focalPointDelta.dx / widget.page.width,
      y: _live.y + d.focalPointDelta.dy / widget.page.height,
      scale: _start.scale * d.scale,
      rotation: _start.rotation + d.rotation,
    );
  }

  /// Tutamaç: merkeze uzaklık boyutu, açı dönüşü belirler.
  void _onHandleMove(PointerMoveEvent event) {
    final layer = context.findAncestorRenderObjectOfType<RenderStack>();
    if (layer == null) return;
    final center =
        Offset(_live.x * widget.page.width, _live.y * widget.page.height);
    final arm = layer.globalToLocal(event.position) - center;
    if (arm.distance < 8) return;
    _update(
      scale: arm.distance / (_baseSize / math.sqrt2),
      rotation: arm.direction - math.pi / 4,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = _baseSize * _live.scale;
    final box = size + _handle;
    final art = StickerArt(_live.art, size: size);

    return Positioned(
      left: _live.x * widget.page.width - box / 2,
      top: _live.y * widget.page.height - box / 2,
      width: box,
      height: box,
      child: Transform.rotate(
        angle: _live.rotation,
        child: widget.isSelected
            ? _buildSelected(art)
            : Center(
                child: GestureDetector(onTap: widget.onSelect, child: art)),
      ),
    );
  }

  Widget _buildSelected(Widget art) {
    return Stack(
      children: [
        Positioned.fill(
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              _EagerScaleRecognizer:
                  GestureRecognizerFactoryWithHandlers<_EagerScaleRecognizer>(
                _EagerScaleRecognizer.new,
                (r) => r
                  ..onStart = ((_) => _start = _live)
                  ..onUpdate = _onScaleUpdate
                  ..onEnd = ((_) => widget.onChanged(_live)),
              ),
            },
            child: Center(
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: Border.all(color: widget.accent, width: 1.4),
                ),
                child: art,
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.topLeft,
          child: _HandleButton(
            icon: Icons.close_rounded,
            label: 'Çıkartmayı kaldır',
            color: const Color(0xFFB3402E),
            onTap: widget.onRemove,
          ),
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: RawGestureDetector(
            gestures: {
              EagerGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                EagerGestureRecognizer.new,
                (_) {},
              ),
            },
            child: Listener(
              onPointerMove: _onHandleMove,
              onPointerUp: (_) => widget.onChanged(_live),
              child: _HandleButton(
                icon: Icons.open_in_full_rounded,
                label: 'Büyüt ve döndür',
                color: widget.accent,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Parmak değer değmez hareketi sahiplenir; yoksa sayfa çevirme öne geçer.
class _EagerScaleRecognizer extends ScaleGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _HandleButton extends StatelessWidget {
  const _HandleButton({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: _StickerItemState._handle,
          height: _StickerItemState._handle,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Icon(icon, size: 15, color: Colors.white),
        ),
      ),
    );
  }
}
