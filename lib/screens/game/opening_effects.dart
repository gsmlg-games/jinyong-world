part of 'opening_scene.dart';

class _Landscape extends StatelessWidget {
  const _Landscape(this.time);

  final double time;

  @override
  Widget build(BuildContext context) {
    final crossing = _fade(time, 3.25, 5.6);
    final home = _fade(time, 13, 14.8);
    final darkness = .72 * _fade(time, 8.4, 9.8) * (1 - _fade(time, 19, 20));
    return Stack(
      fit: StackFit.expand,
      children: [
        if (crossing < 1)
          Transform.scale(
            scale: 1 + .09 * _fade(time, 0, 4) + .38 * crossing,
            child: Image.asset(
              'assets/scenes/rainy_night.webp',
              fit: BoxFit.cover,
            ),
          ),
        if (crossing > 0 && home < 1)
          ClipPath(
            clipper: _InkReveal(crossing),
            child: Transform.scale(
              scale: 1 + .12 * _fade(time, 3.25, 11),
              child: Image.asset(
                'assets/scenes/river_valley.webp',
                fit: BoxFit.cover,
              ),
            ),
          ),
        if (home > 0)
          Opacity(
            opacity: home,
            child: Image.asset('assets/scenes/home.webp', fit: BoxFit.cover),
          ),
        if (darkness > 0) ColoredBox(color: _ink.withValues(alpha: darkness)),
        CustomPaint(painter: _Weather(time, crossing)),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xc903171b),
                Color(0x0003171b),
                Color(0x0003171b),
                Color(0xe003171b),
                Color(0xff03171b),
              ],
              stops: [0, .22, .56, .83, 1],
            ),
          ),
        ),
      ],
    );
  }
}

/// Draw the new world through a spreading, gold-edged pool of ink.
/// Both the clipping path and its illuminated rim use this same contour.
class _InkReveal extends CustomClipper<Path> {
  const _InkReveal(this.amount);

  final double amount;

  @override
  Path getClip(Size size) {
    final bounds = Offset.zero & size;
    if (amount == 1) return Path()..addRect(bounds);
    final radius = bounds.center.distance * amount * 1.15;
    final path = Path();
    for (var i = 0; i < 180; i++) {
      final angle = i * math.pi / 90;
      final edge =
          1 +
          .045 * math.sin(5 * angle + amount * 4) +
          .023 * math.cos(13 * angle) +
          .012 * math.sin(41 * angle);
      final point = bounds.center + Offset.fromDirection(angle, radius * edge);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldReclip(_InkReveal oldClipper) => oldClipper.amount != amount;
}

class _Weather extends CustomPainter {
  const _Weather(this.time, this.crossing);

  final double time;
  final double crossing;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final unit = size.shortestSide;
    final paint = Paint();
    if (crossing < 1) {
      // Rain on the distant window stops at the reader's desk.
      for (var i = 0; i < 120; i++) {
        final x = (i * .618 % 1) * size.width;
        final y =
            ((time * (.63 + i % 4 * .08) + i * .127) % 1) * size.height * .3;
        final length = unit * (.006 + i % 3 * .004);
        paint.color = const Color(0x65c9ebff);
        canvas.drawLine(
          Offset(x, y),
          Offset(x - length / 8, y + length),
          paint,
        );
      }
      final light = _fade(time, 1.4, 3.45) * (1 - _fade(time, 3.5, 4.6));
      final glow = Rect.fromCircle(center: center, radius: unit * .34);
      canvas.drawOval(
        glow,
        Paint()
          ..shader = RadialGradient(
            colors: [
              _paper.withValues(alpha: light),
              _gold.withValues(alpha: light * .5),
              const Color(0x00ffb234),
            ],
          ).createShader(glow),
      );
      if (crossing > 0) {
        final edge = _InkReveal(crossing).getClip(size);
        final rim = Paint()
          ..style = PaintingStyle.stroke
          ..color = _gold
          ..strokeWidth = unit * .024
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * .018);
        canvas.drawPath(edge, rim);
        canvas.drawPath(
          edge,
          rim
            ..maskFilter = null
            ..strokeWidth = 2
            ..color = _paper,
        );
      }
    }

    // A fixed sequence avoids consuming game randomness, including on replay.
    final light = _fade(time, .4, 3) * (1 - _fade(time, 18.8, 20));
    for (var i = 0; i < 86; i++) {
      final t = (time * .13 + i * .371) % 1;
      final x = (i * .618 % 1 - .5) * size.width;
      final y = (.5 - t) * size.height;
      final scatter = Offset(x + math.sin(i + time) * 12, y);
      final point = center + scatter * (.15 + .85 * crossing);
      paint.color = _gold.withValues(alpha: math.sin(t * math.pi) * light);
      canvas.drawCircle(point, .6 + i % 4 * .42, paint);
    }
    if (time > 3.4 && time < 8.5) {
      for (var i = 0; i < 14; i++) {
        final phase = (time - 3.4 - i * .17) / 2.8;
        if (phase > 0 && phase < 1) _page(canvas, center, unit, i, phase);
      }
    }
  }

  // The leaves spiral out of the fold. Perspective makes the nearer leaves
  // accelerate past the reader, with a curved edge as each one turns over.
  void _page(Canvas canvas, Offset center, double unit, int i, double phase) {
    final depth = 1.07 - phase;
    final angle = i * 2.4 + phase * 1.35;
    final position =
        center + Offset.fromDirection(angle, unit * phase * .27 / depth);
    final tilt = math.cos(phase * 9 + i);
    final alpha = _fade(phase, 0, .14) * (1 - _fade(phase, .82, 1));
    final width = unit * .022 / depth;
    final curl = .26 * math.sin(phase * 12 + i);
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(angle + phase * 3);
    canvas.scale(width, width * tilt);
    final page = Path()
      ..moveTo(-1, -.7)
      ..cubicTo(-.2, -.7 + curl, .6, -.7 - curl, 1, -.7)
      ..lineTo(1, .7)
      ..cubicTo(.6, .7 - curl, -.2, .7 + curl, -1, .7)
      ..close();
    final paper = Paint()
      ..shader = LinearGradient(
        colors: [
          _gold.withValues(alpha: alpha),
          _paper.withValues(alpha: alpha),
          Color.lerp(
            _gold,
            const Color(0xffc28841),
            tilt.abs(),
          )!.withValues(alpha: alpha),
          _paper.withValues(alpha: alpha),
        ],
      ).createShader(page.getBounds());
    canvas.drawPath(page, paper);
    final brush = Paint()
      ..color = const Color(0xff903528).withValues(alpha: alpha);
    canvas.drawRect(const Rect.fromLTWH(-.85, .24, .21, .21), brush);
    brush
      ..strokeCap = StrokeCap.round
      ..strokeWidth = .042
      ..color = const Color(0xff3a352a).withValues(alpha: alpha * .67);
    for (var col = 0; col < 7; col++) {
      final x = .78 - .19 * col;
      for (var j = 0; j < 6 - col % 3; j++) {
        final y = -.45 + j * .16 + curl * math.sin(-x * 3) * .36;
        canvas.drawLine(
          Offset(x, y),
          Offset(x - .04 * math.cos(col + j), y + .08),
          brush,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Weather oldDelegate) => oldDelegate.time != time;
}

class _BindingPortrait extends StatelessWidget {
  const _BindingPortrait(this.time, this.player);

  final double time;
  final PlayerProfile player;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final side = math.min(bounds.maxWidth * .93, bounds.maxHeight * .66);
      final reveal = _fade(time, 9, 10.5);
      final bound = _fade(time, 10.7, 11.3);
      return Align(
        alignment: const Alignment(0, -.35),
        child: Opacity(
          opacity: _fade(time, 9, 9.55) * (1 - _fade(time, 13, 13.5)),
          child: SizedBox.square(
            dimension: side,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        Color(0xffcbe8c8),
                        Color(0xff347b72),
                        Color(0x00081c1a),
                      ],
                    ),
                  ),
                  child: SizedBox.expand(),
                ),
                Transform.rotate(
                  angle: (reveal - 1) * .95,
                  child: Transform.scale(
                    scale: 1.3 - .3 * reveal,
                    // Suppress the faint rectangular haze around the gilding
                    // while preserving the glow along the rim.
                    child: ColorFiltered(
                      colorFilter: const ColorFilter.matrix([
                        1,
                        0,
                        0,
                        0,
                        0,
                        0,
                        1,
                        0,
                        0,
                        0,
                        0,
                        0,
                        1,
                        0,
                        0,
                        0,
                        0,
                        0,
                        1.16,
                        -36,
                      ]),
                      child: Image.asset(
                        'assets/scenes/binding_seal.webp',
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
                Opacity(
                  opacity: reveal,
                  child: ClipOval(
                    child: SizedBox.square(
                      dimension: side * .776,
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        maxHeight: side,
                        child: RepaintBoundary(
                          child: PlayerPortrait(player: player),
                        ),
                      ),
                    ),
                  ),
                ),
                if (bound > 0 && bound < 1)
                  Container(
                    width: side * (.65 + .35 * bound),
                    height: side * (.65 + .35 * bound),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _gold.withValues(alpha: 1 - bound),
                        width: 3,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
