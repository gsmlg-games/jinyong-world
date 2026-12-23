import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const atlasGold = Color(0xfff1cf8a);
const atlasTeal = Color(0xff78d8c3);
const atlasPaper = Color(0xfffff3d7);
const atlasInk = Color(0xff0a2326);
const atlasMuted = Color(0xffa1b9b6);

/// A wire is painted behind its endpoints, in the same coordinate space as
/// the widgets. Pan and zoom therefore also transform the hit targets.
typedef Wire = ({
  Offset from,
  Offset to,
  Color color,
  bool vertical,
  bool toHub,
});

Wire wire(
  Offset from,
  Offset to, {
  Color color = const Color(0xff557f7d),
  bool vertical = false,
  bool toHub = false,
}) => (from: from, to: to, color: color, vertical: vertical, toHub: toHub);

class GraphCanvas extends StatelessWidget {
  const GraphCanvas({
    super.key,
    required this.extent,
    required this.wires,
    required this.children,
  });

  final Size extent;
  final List<Wire> wires;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final viewport = bounds.biggest;
      final fit = math.min(
        viewport.width / extent.width,
        viewport.height / extent.height,
      );
      return _Viewport(
        key: ValueKey((extent, viewport)),
        viewport: viewport,
        fit: fit,
        extent: extent,
        child: SizedBox.fromSize(
          size: extent,
          child: CustomPaint(
            painter: _Wires(wires),
            child: Stack(clipBehavior: Clip.none, children: children),
          ),
        ),
      );
    },
  );
}

class _Viewport extends StatefulWidget {
  const _Viewport({
    super.key,
    required this.viewport,
    required this.extent,
    required this.fit,
    required this.child,
  });
  final Size viewport;
  final Size extent;
  final double fit;
  final Widget child;

  @override
  State<_Viewport> createState() => _ViewportState();
}

class _ViewportState extends State<_Viewport> {
  final _controller = TransformationController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    final size = widget.extent * widget.fit;
    _controller.value = Matrix4.identity()
      ..translateByDouble(
        (widget.viewport.width - size.width) / 2,
        (widget.viewport.height - size.height) / 2,
        0,
        1,
      )
      ..scaleByDouble(widget.fit, widget.fit, widget.fit, 1);
  }

  void _zoom(double factor) {
    final matrix = _controller.value;
    final scale = matrix.getMaxScaleOnAxis();
    final target = (scale * factor).clamp(widget.fit * .65, widget.fit * 3.5);
    final center = _controller.toScene(widget.viewport.center(Offset.zero));
    _controller.value = matrix.clone()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..scaleByDouble(target / scale, target / scale, target / scale, 1)
      ..translateByDouble(-center.dx, -center.dy, 0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final small = widget.viewport.width < 660;
    return Stack(
      fit: StackFit.expand,
      children: [
        InteractiveViewer(
          key: const ValueKey('story-canvas'),
          transformationController: _controller,
          constrained: false,
          boundaryMargin: const EdgeInsets.all(double.infinity),
          minScale: widget.fit * .65,
          maxScale: widget.fit * 3.5,
          child: widget.child,
        ),
        Positioned(
          right: small ? 6 : 12,
          bottom: small ? 4 : 10,
          child: Material(
            color: const Color(0xed0a2125),
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: Color(0x665a9891)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: '缩小',
                  onPressed: () => _zoom(.8),
                  icon: const Icon(Icons.remove, size: 19),
                ),
                if (!small)
                  ValueListenableBuilder<Matrix4>(
                    valueListenable: _controller,
                    builder: (_, matrix, _) => SizedBox(
                      width: 48,
                      child: Text(
                        '${(matrix.getMaxScaleOnAxis() / widget.fit * 100).round()}%',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: atlasPaper),
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: '放大',
                  onPressed: () => _zoom(1.25),
                  icon: const Icon(Icons.add, size: 19),
                ),
                IconButton(
                  tooltip: '适应画布',
                  onPressed: _reset,
                  icon: const Icon(Icons.fit_screen_outlined, size: 20),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Wires extends CustomPainter {
  const _Wires(this.wires);
  final List<Wire> wires;

  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final (:from, :to, :color, :vertical, :toHub) in wires) {
      // Keep the outer arcs clear of the four central finale nodes.
      final dx = vertical ? 0.0 : (to.dx - from.dx);
      final bend = toHub ? .31 : .49;
      final dy = vertical ? (to.dy - from.dy) * .49 : 0.0;
      final path = Path()
        ..moveTo(from.dx, from.dy)
        ..cubicTo(
          from.dx + dx * bend,
          from.dy + dy,
          to.dx - dx * (toHub ? .95 : .49),
          to.dy - dy,
          to.dx,
          to.dy,
        );
      canvas.drawPath(
        path,
        brush
          ..color = color.withValues(alpha: .13)
          ..strokeWidth = 6,
      );
      canvas.drawPath(
        path,
        brush
          ..color = color
          ..strokeWidth = 1.6,
      );
      for (final point in [from, to]) {
        canvas.drawCircle(point, 4.8, Paint()..color = atlasInk);
        canvas.drawCircle(point, 3.5, brush..strokeWidth = 1.6);
      }
      if (vertical &&
          (to.dy - from.dy).abs() > 21 &&
          (to.dx - from.dx).abs() < 2) {
        final mid = (from + to) * .5;
        canvas.drawPath(
          Path()
            ..moveTo(mid.dx - 4, mid.dy - 2)
            ..relativeLineTo(4, 4)
            ..relativeLineTo(4, -4),
          brush,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Wires oldDelegate) => wires != oldDelegate.wires;
}

class AtlasGrid extends CustomPainter {
  const AtlasGrid();

  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()..strokeWidth = .7;
    for (double x = 0; x <= size.width; x += 24) {
      brush.color = x % 120 == 0
          ? const Color(0x1c91c7b8)
          : const Color(0x0e91c7b8);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), brush);
    }
    for (double y = 0; y <= size.height; y += 24) {
      brush.color = y % 120 == 0
          ? const Color(0x1c91c7b8)
          : const Color(0x0e91c7b8);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), brush);
    }
  }

  @override
  bool shouldRepaint(AtlasGrid oldDelegate) => false;
}
