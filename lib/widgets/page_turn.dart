import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Kitabı dışarıdan (oklar, "yeni sayfa") çevirmek için.
class PageTurnController {
  _PageTurnViewState? _state;

  void next() => _state?._step(1);
  void previous() => _state?._step(-1);

  /// [opening] görünümüne tek yaprak çevirerek gider.
  void goTo(int opening) => _state?._goTo(opening);
}

/// Sayfaları gerçek kâğıt gibi bükerek çeviren kitap.
///
/// Çevirme sırasında widget'lar yeniden çizilmez: sayfaların GPU'daki
/// görüntüleri alınır ve yalnızca bir üçgen ağı bükülür. Komşu sayfalar açık
/// sayfanın altında hazır beklediği için hareket beklemeden başlar.
///
/// "Açılım" (opening) ekranda görünen birimdir: dar ekranda bir sayfa, geniş
/// ekranda karşılıklı iki sayfa.
class PageTurnView extends StatefulWidget {
  const PageTurnView({
    super.key,
    required this.controller,
    required this.pageCount,
    required this.isSpread,
    required this.opening,
    required this.onOpeningChanged,
    required this.pageBuilder,
    required this.pageId,
    required this.paperColor,
    required this.padding,
    required this.frame,
    this.onTapBeforeTurn,
  });

  final PageTurnController controller;
  final int pageCount;
  final bool isSpread;
  final int opening;
  final ValueChanged<int> onOpeningChanged;

  /// Geniş ekranda sayfa sayısı tekse son sağ sayfa için de çağrılır.
  final Widget Function(BuildContext context, int pageIndex) pageBuilder;
  final String Function(int pageIndex) pageId;
  final Color paperColor;
  final EdgeInsets padding;

  /// Sayfaların arkasındaki kapak.
  final Widget frame;

  /// `true` dönerse dokunuş tüketilmiştir ve sayfa çevrilmez.
  final bool Function()? onTapBeforeTurn;

  @override
  State<PageTurnView> createState() => _PageTurnViewState();
}

class _PageTurnViewState extends State<PageTurnView>
    with SingleTickerProviderStateMixin {
  static const _fullTurn = Duration(milliseconds: 620);

  /// 0: yaprak sağda düz duruyor, 1: tamamen sola çevrilmiş.
  late final AnimationController _progress = AnimationController(vsync: this)
    ..addStatusListener(_onStatus);

  final Map<String, GlobalKey> _boundaries = {};
  _Leaf? _leaf;
  int? _landing;
  int? _jumpTarget;
  int _queued = 0;
  bool _dragging = false;

  int get _pagesPerOpening => widget.isSpread ? 2 : 1;
  int get _openingCount => (widget.pageCount / _pagesPerOpening).ceil();

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
  }

  @override
  void didUpdateWidget(covariant PageTurnView old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller._state = null;
      widget.controller._state = this;
    }
    if (old.isSpread != widget.isSpread) _abandon();
  }

  @override
  void dispose() {
    if (widget.controller._state == this) widget.controller._state = null;
    _progress.dispose();
    _leaf?.dispose();
    super.dispose();
  }

  void _abandon() {
    _progress.stop();
    _leaf?.dispose();
    _leaf = null;
    _landing = null;
    _jumpTarget = null;
    _queued = 0;
    _dragging = false;
  }

  // --- Çevirme akışı -------------------------------------------------------

  void _step(int delta) {
    if (_dragging) return;
    if (_leaf != null) {
      // Art arda dokunuş: süren çevirmeyi bitir, sıradakini hemen başlat.
      _queued = delta;
      _progress.value = _progress.velocity >= 0 ? 1 : 0;
      _finish();
      return;
    }
    _goTo(widget.opening + delta);
  }

  Future<void> _goTo(int target) async {
    if (target < 0 || target == widget.opening || _leaf != null) return;
    if ((target - widget.opening).abs() > 1 || target >= _openingCount) {
      // Uzak ya da az önce eklenmiş sayfa: önce ekranın altında kurulsun.
      setState(() => _jumpTarget = target);
      await WidgetsBinding.instance.endOfFrame;
      // Fotoğrafları çözülecek kadar bekle, yoksa yaprak boş çevrilir.
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (!mounted || _leaf != null || target >= _openingCount) return;
    }
    if (!_lift(target)) return;
    _settle(target > widget.opening ? 1 : 0);
  }

  /// Yaprağı yerinden kaldırır; [target] ile şimdiki açılım arasında kurulur.
  bool _lift(int target) {
    final from = widget.opening;
    if (target < 0 || target >= _openingCount || target == from) return false;
    final before = math.min(from, target);
    final after = math.max(from, target);

    ui.Image? shot(int pageIndex) {
      if (pageIndex >= _openingCount * _pagesPerOpening) return null;
      final boundary = _boundaries[_idOf(pageIndex)]
          ?.currentContext
          ?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null || !boundary.hasSize || boundary.size.isEmpty) {
        return null;
      }
      return boundary.toImageSync(
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      );
    }

    final leaf = widget.isSpread
        ? _Leaf(
            underLeft: shot(before * 2),
            front: shot(before * 2 + 1),
            back: shot(after * 2),
            under: shot(after * 2 + 1),
          )
        : _Leaf(front: shot(before), under: shot(after));
    if (leaf.front == null || leaf.under == null) {
      leaf.dispose();
      return false;
    }
    _progress.value = target > from ? 0 : 1;
    setState(() {
      _leaf = leaf;
      _landing = target;
    });
    return true;
  }

  void _settle(double end, {bool fromHand = false}) {
    final left = (end - _progress.value).abs();
    if (left < 0.001) {
      _finish();
      return;
    }
    _progress.animateTo(
      end,
      duration: Duration(
        milliseconds: math.max(150, (_fullTurn.inMilliseconds * left).round()),
      ),
      curve: fromHand ? Curves.easeOutCubic : Curves.easeInOutSine,
    );
  }

  void _onStatus(AnimationStatus status) {
    if (status.isAnimating || _dragging || _leaf == null) return;
    // animateTo bittiğinde uçlardayız; ara değer elle sürüklemedir.
    if (_progress.value == 0 || _progress.value == 1) _finish();
  }

  void _finish() {
    final leaf = _leaf;
    final landing = _landing;
    if (leaf == null || landing == null) return;
    final from = widget.opening;
    final turned =
        landing > from ? _progress.value > 0.5 : _progress.value < 0.5;
    _progress.stop();
    setState(() {
      _leaf = null;
      _landing = null;
      _jumpTarget = null;
    });
    if (turned) widget.onOpeningChanged(landing);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      leaf.dispose();
      final queued = _queued;
      _queued = 0;
      if (mounted && queued != 0) _step(queued);
    });
  }

  // --- Dokunma -------------------------------------------------------------

  double _dragSpan = 1;

  void _onDragUpdate(DragUpdateDetails details) {
    final dx = details.primaryDelta ?? 0;
    if (_leaf == null) {
      if (dx == 0 || !_lift(widget.opening + (dx < 0 ? 1 : -1))) return;
      _dragging = true;
    } else if (!_dragging) {
      // Kendi kendine dönen yaprağı havada yakala.
      _progress.stop();
      _dragging = true;
    }
    _progress.value = (_progress.value - dx / _dragSpan).clamp(0.0, 1.0);
  }

  void _onDragEnd(double velocity) {
    if (!_dragging) return;
    _dragging = false;
    if (_leaf == null) return;
    final double end;
    if (velocity.abs() > 250) {
      end = velocity < 0 ? 1 : 0;
    } else {
      // Yolun üçte birini geçen sayfa çevrilmiş sayılır.
      final forward = _landing! > widget.opening;
      end = forward
          ? (_progress.value > 0.33 ? 1 : 0)
          : (_progress.value < 0.67 ? 0 : 1);
    }
    _settle(end, fromHand: true);
  }

  // --- Çizim ---------------------------------------------------------------

  String _idOf(int pageIndex) =>
      pageIndex < widget.pageCount ? widget.pageId(pageIndex) : '__blank__';

  Widget _buildPage(int pageIndex) {
    final id = _idOf(pageIndex);
    return RepaintBoundary(
      key: _boundaries.putIfAbsent(id, GlobalKey.new),
      child: widget.pageBuilder(context, pageIndex),
    );
  }

  Widget _buildOpening(int opening) {
    final current = opening == widget.opening;
    final first = opening * _pagesPerOpening;
    return Positioned.fill(
      key: ValueKey('acilim-${_idOf(first)}'),
      child: IgnorePointer(
        ignoring: !current || _leaf != null,
        child: ExcludeFocus(
          excluding: !current,
          child: ExcludeSemantics(
            excluding: !current,
            child: widget.isSpread
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _buildPage(first)),
                      Expanded(child: _buildPage(first + 1)),
                    ],
                  )
                : _buildPage(first),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.opening;
    // Açık sayfa en üstte; komşular altında çizili ve hazır bekler.
    final mounted = <int>{
      if (_jumpTarget != null) _jumpTarget!,
      current - 1,
      current + 1,
      current,
    }.where((i) => i >= 0 && i < _openingCount).toList();
    final live = {
      for (final i in mounted)
        for (var p = 0; p < _pagesPerOpening; p++)
          _idOf(i * _pagesPerOpening + p),
    };
    _boundaries.removeWhere((id, _) => !live.contains(id));

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - widget.padding.horizontal;
        _dragSpan = math.max(1, widget.isSpread ? width : width * 0.9);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            if (widget.onTapBeforeTurn?.call() ?? false) return;
            _step(
                details.localPosition.dx >= constraints.maxWidth / 2 ? 1 : -1);
          },
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: (d) => _onDragEnd(d.primaryVelocity ?? 0),
          onHorizontalDragCancel: () => _onDragEnd(0),
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              widget.frame,
              Padding(
                padding: widget.padding,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final i in mounted) _buildOpening(i),
                    if (_leaf case final leaf?)
                      Positioned.fill(
                        key: const ValueKey('yaprak'),
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _LeafPainter(
                              leaf: leaf,
                              progress: _progress,
                              isSpread: widget.isSpread,
                              paper: widget.paperColor,
                              lowerCornerLeads: _landing! > current,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Çevrilen yaprağın ve altında kalan sayfaların görüntüleri.
class _Leaf {
  _Leaf({this.underLeft, this.under, this.front, this.back});

  final ui.Image? underLeft;
  final ui.Image? under;
  final ui.Image? front;
  final ui.Image? back;

  void dispose() {
    for (final image in [underLeft, under, front, back]) {
      image?.dispose();
    }
  }
}

/// Yaprağı ciltten menteşeli, serbest kenarı kıvrılan bir yay olarak çizer.
///
/// Kıvrım dönüşün ortasında en fazladır ve bir köşe önden gider; sayfayı elle
/// kaldırınca olduğu gibi. Izgara ciltten dışarı doğru çizildiğinden kıvrılıp
/// öne gelen kısım, derinlik tamponu olmadan doğru biçimde üstte kalır.
class _LeafPainter extends CustomPainter {
  _LeafPainter({
    required this.leaf,
    required this.progress,
    required this.isSpread,
    required this.paper,
    required this.lowerCornerLeads,
  }) : super(repaint: progress);

  static const _columns = 36;
  static const _rows = 14;

  final _Leaf leaf;
  final Animation<double> progress;
  final bool isSpread;
  final Color paper;
  final bool lowerCornerLeads;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    final pageW = isSpread ? size.width / 2 : size.width;
    final hingeX = isSpread ? pageW : 0.0;
    final rightPage = Rect.fromLTWH(hingeX, 0, pageW, size.height);

    if (leaf.underLeft != null) {
      _drawFlat(
          canvas, leaf.underLeft!, Rect.fromLTWH(0, 0, pageW, size.height));
    }
    if (leaf.under != null) {
      _drawFlat(canvas, leaf.under!, rightPage);
    } else {
      canvas.drawRect(rightPage, Paint()..color = paper);
    }

    final lift = math.sin(math.pi * t);
    final mesh = _bend(t, lift, pageW, size.height, hingeX);
    _drawShadow(canvas, size, lift, hingeX, mesh.freeEdgeX);

    // Tek sayfada yaprağın yatacağı sol sayfa yoktur; yatarken silinir.
    final fade = isSpread ? 1.0 : 1 - ((t - 0.62) / 0.34).clamp(0.0, 1.0);
    if (fade <= 0) return;

    if (mesh.front.isNotEmpty && leaf.front != null) {
      _drawMesh(canvas, mesh, mesh.front, leaf.front!, fade, mirrored: false);
    }
    if (mesh.back.isNotEmpty) {
      if (leaf.back != null) {
        _drawMesh(canvas, mesh, mesh.back, leaf.back!, fade, mirrored: true);
      } else {
        _drawPaperBack(canvas, mesh, fade);
      }
    }
  }

  void _drawFlat(Canvas canvas, ui.Image image, Rect target) {
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      target,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// Kalkan yaprağın alttaki sayfaya düşürdüğü gölge: ciltte koyu, serbest
  /// kenarın biraz ötesinde biter.
  void _drawShadow(
    Canvas canvas,
    Size size,
    double lift,
    double hingeX,
    double freeEdgeX,
  ) {
    if (lift < 0.01) return;
    final reach = freeEdgeX - hingeX;
    if (!isSpread && reach < 0) return;
    final end = freeEdgeX + (reach >= 0 ? 1 : -1) * (14 + 46 * lift);
    final rect = Rect.fromLTRB(
      math.min(hingeX, end),
      0,
      math.max(hingeX, end),
      size.height,
    ).intersect(Offset.zero & size);
    if (rect.width <= 0) return;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(hingeX, 0),
          Offset(end, 0),
          [
            Colors.black.withValues(alpha: 0.34 * lift),
            Colors.black.withValues(alpha: 0.26 * lift),
            Colors.transparent,
          ],
          const [0, 0.72, 1],
        ),
    );
  }

  _Mesh _bend(
      double t, double lift, double pageW, double pageH, double hingeX) {
    const stride = _columns + 1;
    const count = stride * (_rows + 1);
    final positions = Float32List(count * 2);
    final angles = Float32List(count);
    final depth = math.max(2600.0, pageW * 4.2);
    final eyeY = pageH / 2;
    final curl = 0.95 * lift;
    final hinge = math.max(0.0, math.pi * t - curl);
    var freeEdgeSum = 0.0;

    for (var row = 0; row <= _rows; row++) {
      final v = row / _rows;
      final lead = 0.7 + 0.6 * (lowerCornerLeads ? v : 1 - v);
      final edge = math.min(math.pi, math.pi * t + curl * lead);
      final bend = edge - hinge;
      for (var col = 0; col <= _columns; col++) {
        final along = col / _columns;
        final s = along * pageW;
        final angle = hinge + bend * along;
        final double x;
        final double z;
        if (bend < 0.001) {
          x = s * math.cos(hinge);
          z = s * math.sin(hinge);
        } else {
          final radius = pageW / bend;
          x = radius * (math.sin(angle) - math.sin(hinge));
          z = radius * (math.cos(hinge) - math.cos(angle));
        }
        // Göz cildin tam üstünde: cilt kenarı dönüş boyunca yerinden oynamaz.
        final w = (depth - z) / depth;
        final i = row * stride + col;
        positions[i * 2] = hingeX + x / w;
        positions[i * 2 + 1] = eyeY + (v * pageH - eyeY) / w;
        angles[i] = angle;
        if (col == _columns) freeEdgeSum += positions[i * 2];
      }
    }

    final front = <int>[];
    final back = <int>[];
    for (var col = 0; col < _columns; col++) {
      for (var row = 0; row < _rows; row++) {
        final a = row * stride + col;
        final b = a + 1;
        final c = a + stride;
        final d = c + 1;
        final facing =
            math.cos((angles[a] + angles[b] + angles[c] + angles[d]) / 4);
        (facing >= 0 ? front : back).addAll([a, b, c, b, d, c]);
      }
    }
    return _Mesh(
      positions: positions,
      angles: angles,
      front: front,
      back: back,
      freeEdgeX: freeEdgeSum / (_rows + 1),
    );
  }

  /// Köşe renkleri: [tint] ile ışığın çarpımı. Saydamlık da burada taşınır,
  /// çünkü boyanın kendi rengi her çizim motorunda hesaba katılmıyor.
  Int32List _shades(_Mesh mesh, Color tint, double opacity) {
    final colors = Int32List(mesh.angles.length);
    for (var i = 0; i < colors.length; i++) {
      // Işık hafif cilt tarafından gelir; düz kâğıt tam aydınlıktır.
      final lit = (math.cos(mesh.angles[i] - 0.35).abs() / math.cos(0.35))
          .clamp(0.0, 1.0);
      final level = 0.66 + 0.34 * lit;
      colors[i] = Color.from(
        alpha: opacity,
        red: tint.r * level,
        green: tint.g * level,
        blue: tint.b * level,
      ).toARGB32();
    }
    return colors;
  }

  void _drawMesh(
    Canvas canvas,
    _Mesh mesh,
    List<int> indices,
    ui.Image image,
    double opacity, {
    required bool mirrored,
  }) {
    final uv = Float32List(mesh.positions.length);
    for (var i = 0; i < mesh.angles.length; i++) {
      final along = (i % (_columns + 1)) / _columns;
      final v = (i ~/ (_columns + 1)) / _rows;
      uv[i * 2] = (mirrored ? 1 - along : along) * image.width;
      uv[i * 2 + 1] = v * image.height;
    }
    final vertices = ui.Vertices.raw(
      VertexMode.triangles,
      mesh.positions,
      textureCoordinates: uv,
      colors: _shades(mesh, Colors.white, opacity),
      indices: Uint16List.fromList(indices),
    );
    final shader = ui.ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.medium,
    );
    canvas.drawVertices(
      vertices,
      BlendMode.modulate,
      Paint()..shader = shader,
    );
    vertices.dispose();
    shader.dispose();
  }

  void _drawPaperBack(Canvas canvas, _Mesh mesh, double opacity) {
    final vertices = ui.Vertices.raw(
      VertexMode.triangles,
      mesh.positions,
      colors: _shades(mesh, paper, opacity),
      indices: Uint16List.fromList(mesh.back),
    );
    canvas.drawVertices(
      vertices,
      BlendMode.modulate,
      Paint()..color = Colors.white,
    );
    vertices.dispose();
  }

  @override
  bool shouldRepaint(covariant _LeafPainter old) => old.leaf != leaf;
}

class _Mesh {
  const _Mesh({
    required this.positions,
    required this.angles,
    required this.front,
    required this.back,
    required this.freeEdgeX,
  });

  final Float32List positions;
  final Float32List angles;
  final List<int> front;
  final List<int> back;
  final double freeEdgeX;
}
