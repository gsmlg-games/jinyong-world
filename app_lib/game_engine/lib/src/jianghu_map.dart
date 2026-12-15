import 'dart:math' as math;

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';

import 'package:app_game_core/app_game_core.dart';

/// A presentation-only map. All travel requests are validated by the reducer.
class JianghuMap extends FlameGame with TapCallbacks {
  JianghuMap({
    required this.content,
    required this.state,
    required this.onLocationTap,
  });

  final WorldContent content;
  GameState state;
  final void Function(String id) onLocationTap;

  @override
  Color backgroundColor() => const Color(0xffdfd1af);

  Offset _point(Location location) {
    final side = math.min(46.0, size.x * 0.12);
    final top = size.y < 320 ? 10.0 : math.min(100.0, size.y * 0.28);
    final bottom = math.min(72.0, size.y * 0.22);
    return Offset(
      side + location.x * (size.x - side * 2),
      top + location.y * (size.y - top - bottom),
    );
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (size.x <= 0 || size.y <= 0) return;
    final bounds = Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xffefe3c7), Color(0xffb9bea4)],
        ).createShader(bounds),
    );
    final ridge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xff536e5c).withValues(alpha: 0.15);
    for (var i = 0; i < 11; i++) {
      final y = size.y * (0.18 + i * 0.072);
      final path = Path()
        ..moveTo(-20, y)
        ..cubicTo(
          size.x * 0.28,
          y - 70,
          size.x * 0.35,
          y + 60,
          size.x * 0.58,
          y - 28,
        )
        ..cubicTo(
          size.x * 0.78,
          y - 110,
          size.x * 0.85,
          y + 35,
          size.x + 20,
          y - 20,
        );
      canvas.drawPath(path, ridge);
    }
    final river = Path()
      ..moveTo(size.x * 0.67, -20)
      ..cubicTo(
        size.x * 0.32,
        size.y * 0.36,
        size.x * 0.87,
        size.y * 0.51,
        size.x * 0.43,
        size.y + 20,
      );
    canvas.drawPath(
      river,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..color = const Color(0xff7ba59d).withValues(alpha: 0.35),
    );
    // The app bar already labels the map. Leave room for the new home
    // and village markers when playing on a short landscape screen.
    if (size.y >= 320) {
      _text(
        canvas,
        '江 湖 舆 图',
        const Offset(26, 22),
        23,
        const Color(0xff294339),
      );
      _text(
        canvas,
        '点选地点 · 即刻前往',
        const Offset(27, 56),
        11,
        const Color(0xff53685a),
      );
    }

    for (final location in content.locations) {
      final availability = locationAvailability(location, state);
      if (availability == Availability.hidden) continue;
      final point = _point(location);
      final locked = availability == Availability.locked;
      final current = location.id == state.locationId;
      final color = locked ? const Color(0xff7c8175) : const Color(0xff214d43);
      if (current) {
        canvas.drawCircle(
          point,
          27,
          Paint()..color = color.withValues(alpha: 0.12),
        );
        canvas.drawCircle(
          point,
          25,
          Paint()
            ..color = color.withValues(alpha: 0.6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
      canvas.drawCircle(point, 14, Paint()..color = color);
      canvas.drawCircle(point, 4, Paint()..color = const Color(0xfff3e5c3));
      _text(
        canvas,
        location.name,
        point + const Offset(0, 26),
        16,
        color,
        centered: true,
      );
      if ((current || locked) && size.y >= 240) {
        _text(
          canvas,
          current ? '所在之地' : '暂不可访问',
          point + const Offset(0, 49),
          10,
          color,
          centered: true,
        );
      }
    }
  }

  void _text(
    Canvas canvas,
    String value,
    Offset position,
    double fontSize,
    Color color, {
    bool centered = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'JianghuSans',
          color: color,
          fontSize: fontSize,
          height: 1.3,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      position - Offset(centered ? painter.width / 2 : 0, 0),
    );
    painter.dispose();
  }

  @override
  void onTapUp(TapUpEvent event) {
    final point = Offset(event.localPosition.x, event.localPosition.y);
    Location? nearest;
    var nearestDistance = 36.0;
    for (final location in content.locations) {
      if (locationAvailability(location, state) == Availability.hidden) {
        continue;
      }
      final distance = (point - _point(location)).distance;
      if (distance <= nearestDistance) {
        nearest = location;
        nearestDistance = distance;
      }
    }
    if (nearest != null) onLocationTap(nearest.id);
  }
}
