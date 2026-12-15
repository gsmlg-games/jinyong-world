import 'dart:ui' as ui;

import 'package:app_game_player/app_game_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap.dart';

class PlayerPortrait extends StatefulWidget {
  const PlayerPortrait({super.key, required this.player});

  final PlayerProfile player;

  @override
  State<PlayerPortrait> createState() => _PlayerPortraitState();
}

class _PlayerPortraitState extends State<PlayerPortrait> {
  ui.FragmentShader? _shader;

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 561 / 701,
    child: FutureBuilder<PortraitArt>(
      future: portraitArt,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Icon(Icons.broken_image_outlined, semanticLabel: '无法加载立绘'),
          );
        }
        if (!snapshot.hasData) return const SizedBox.shrink();
        final art = snapshot.requireData;
        return CustomPaint(
          painter: _PortraitPainter(
            widget.player,
            art,
            _shader ??= art.program.fragmentShader(),
          ),
        );
      },
    ),
  );
}

class _PortraitPainter extends CustomPainter {
  const _PortraitPainter(this.player, this.art, this.shader);

  final PlayerProfile player;
  final PortraitArt art;
  final ui.FragmentShader shader;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final index = player.hairStyle.index;
    shader
      ..setImageSampler(
        0,
        player.gender == PlayerGender.male ? art.male : art.female,
        filterQuality: ui.FilterQuality.medium,
      )
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, (index % 2).toDouble())
      ..setFloat(3, (index ~/ 2).toDouble());
    var offset = 4;
    for (final shade in [
      player.hairSwatch,
      player.skinSwatch,
      player.robeSwatch,
      player.sashSwatch,
      player.innerSwatch,
    ]) {
      final color = Color(0xff000000 | shade.rgb);
      shader
        ..setFloat(offset++, color.r)
        ..setFloat(offset++, color.g)
        ..setFloat(offset++, color.b);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_PortraitPainter oldDelegate) =>
      player != oldDelegate.player;
}
