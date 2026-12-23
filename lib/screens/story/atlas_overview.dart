part of 'story_atlas.dart';

const _slate = Color(0xff5d8585);
const _faded = Color(0xff859f9e);

const _seals = [
  Color(0xff89c3e3),
  Color(0xffa0cde2),
  Color(0xffe1b97b),
  Color(0xff78c8ac),
  Color(0xffe99573),
  Color(0xffddc595),
  Color(0xffb1a2db),
];

extension _Overview on _StoryAtlasState {
  Widget _overview(bool narrow) {
    final state = widget.state;
    final size = narrow ? const Size(374, 705) : const Size(1060, 644);
    final children = <Widget>[];
    final wires = <Wire>[];
    final hub = narrow
        ? const Rect.fromLTWH(87, 439, 200, 50)
        : const Rect.fromLTWH(450, 11, 160, 160);
    for (final (index, story) in _campaign.stories.indexed) {
      final row = index % 7;
      final left = index < 7;
      final done = story.completed(state);
      final active = story.chosenRoute(state) != null;
      final tone = done
          ? atlasGold
          : active
          ? atlasTeal
          : _slate;
      final rect = narrow
          ? Rect.fromLTWH(left ? 6 : 208, 8 + row * 59, 160, 51)
          : Rect.fromLTWH(left ? 24 : 746, 18 + row * 82, 290, 68);
      final from = left ? rect.centerRight : rect.centerLeft;
      final angle = (row - 3) * .245;
      final to = narrow
          ? Offset(hub.center.dx, from.dy)
          : hub.center +
                Offset(
                  (left ? -1 : 1) * math.cos(angle) * 78,
                  math.sin(angle) * 78,
                );
      wires.add(wire(from, to, color: tone, toHub: !narrow));
      children.add(
        Positioned.fromRect(
          rect: rect,
          child: _BookNode(
            story: story,
            chapter: story.nextEvent(state) ?? story.opening,
            narrow: narrow,
            color: _seals[row],
            done: done,
            active: active,
            index: index + 1,
            onTap: () => _select(story),
          ),
        ),
      );
    }
    if (narrow) {
      wires.insert(
        0,
        wire(const Offset(187, 33.5), hub.topCenter, vertical: true),
      );
    }
    children.add(
      Positioned.fromRect(
        rect: hub,
        child: _GatheredSeal(count: _count, compact: narrow),
      ),
    );
    final rects = <Rect>[];
    for (final phase in FinaleStage.values) {
      final i = phase.index;
      final current = _stage == phase;
      final passed = _stage != null && _stage.index > i;
      final rect = narrow
          ? Rect.fromLTWH(
              (i == 0 || i == 3) ? 6 : 208,
              i < 2 ? 515 : 593,
              160,
              54,
            )
          : Rect.fromLTWH(405, 203 + i * 101, 250, 70);
      Offset start;
      Offset end;
      final sideways = narrow && (i == 1 || i == 3);
      if (sideways) {
        start = i == 1 ? rects.last.centerRight : rects.last.centerLeft;
        end = i == 1 ? rect.centerLeft : rect.centerRight;
      } else {
        start = i == 0 ? hub.bottomCenter : rects.last.bottomCenter;
        end = rect.topCenter;
      }
      wires.add(
        wire(
          start,
          end,
          vertical: !sideways,
          color: current || passed ? atlasGold : _slate,
        ),
      );
      rects.add(rect);
      children.add(
        Positioned.fromRect(
          rect: rect,
          child: _StageNode(
            phase: phase,
            title: _campaign.scenes[phase]!.title,
            narrow: narrow,
            active: current,
            passed: passed,
            onTap: () => _stageInfo(phase),
          ),
        ),
      );
    }
    return GraphCanvas(extent: size, wires: wires, children: children);
  }
}

class _BookNode extends StatelessWidget {
  const _BookNode({
    required this.story,
    required this.index,
    required this.chapter,
    required this.narrow,
    required this.color,
    required this.done,
    required this.active,
    required this.onTap,
  });

  final StoryLine story;
  final int index;
  final StoryEvent chapter;
  final bool narrow;
  final Color color;
  final bool done;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = done
        ? atlasGold
        : active
        ? atlasTeal
        : color;
    final status = done
        ? '已获书'
        : active
        ? '进行中'
        : '待寻访';
    return _Tile(
      key: ValueKey('book-${story.bookId}'),
      onTap: onTap,
      label: '${story.title} · $status · ${chapter.title}',
      accent: accent,
      emphasis: done || active,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: narrow ? 8 : 15),
        child: Row(
          children: [
            Container(
              width: narrow ? 25 : 39,
              height: narrow ? 33 : 48,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: .1),
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(2),
                  right: Radius.circular(5),
                ),
                border: Border.all(color: accent.withValues(alpha: .78)),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 3,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 1,
                      color: accent.withValues(alpha: .5),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 3),
                    child: Text(
                      story.title[0],
                      style: TextStyle(
                        fontSize: narrow ? 14 : 21,
                        color: accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: narrow ? 7 : 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      story.title,
                      style: TextStyle(
                        color: done ? atlasGold : atlasPaper,
                        fontSize: narrow ? 14 : 19,
                        letterSpacing: narrow ? .25 : 1.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(height: narrow ? 1 : 3),
                  Text(
                    done ? '已获天书' : chapter.title,
                    style: TextStyle(
                      fontSize: narrow ? 11 : 13,
                      color: active || done ? accent : atlasMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            if (!narrow) ...[
              Text(
                index.toString().padLeft(2, '0'),
                style: TextStyle(
                  color: accent.withValues(alpha: .72),
                  letterSpacing: 1.5,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 9),
            ],
            Icon(
              done
                  ? Icons.check_circle_outline
                  : active
                  ? Icons.adjust
                  : Icons.radio_button_unchecked,
              size: narrow ? 14 : 19,
              color: done || active ? accent : _faded,
            ),
          ],
        ),
      ),
    );
  }
}

class _StageNode extends StatelessWidget {
  const _StageNode({
    required this.phase,
    required this.title,
    required this.narrow,
    required this.active,
    required this.passed,
    required this.onTap,
  });

  final FinaleStage phase;
  final String title;
  final bool narrow;
  final bool active;
  final bool passed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, legend) = switch (phase) {
      FinaleStage.tournament => (Icons.sports_martial_arts, '一对一 · 七场车轮战'),
      FinaleStage.departure => (Icons.sailing_outlined, '整装 · 准备离开'),
      FinaleStage.showdown => (Icons.groups_outlined, '一人迎战七位英雄'),
      FinaleStage.ending => (Icons.wb_twilight, '归去 · 全剧终'),
    };
    final tone = active || passed ? atlasGold : atlasMuted;
    return _Tile(
      key: ValueKey('stage-${phase.name}'),
      accent: tone,
      emphasis: active || passed,
      label:
          '$title · $legend · ${active
              ? '当前'
              : passed
              ? '完成'
              : '未开启'}',
      onTap: onTap,
      child: Row(
        children: [
          SizedBox(width: narrow ? 6 : 14),
          Icon(icon, size: narrow ? 22 : 29, color: tone),
          SizedBox(width: narrow ? 5 : 13),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: active ? atlasGold : atlasPaper,
                    letterSpacing: 1.6,
                    fontSize: narrow ? 14 : 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    legend,
                    style: TextStyle(color: tone, fontSize: narrow ? 11 : 13),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            passed
                ? Icons.check_circle_outline
                : active
                ? Icons.play_arrow_rounded
                : Icons.lock_outline,
            size: narrow ? 14 : 18,
            color: tone,
          ),
          SizedBox(width: narrow ? 7 : 15),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.accent,
    required this.emphasis,
    required this.onTap,
    required this.label,
    required this.child,
  });

  final Color accent;
  final bool emphasis;
  final VoidCallback onTap;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: Material(
      color: const Color(0xf4102c31),
      clipBehavior: Clip.antiAlias,
      shape: BeveledRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: accent.withValues(alpha: emphasis ? .95 : .53),
          width: emphasis ? 1.4 : .9,
        ),
      ),
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              accent.withValues(alpha: emphasis ? .24 : .095),
              const Color(0x0013292c),
            ],
          ),
        ),
        child: InkWell(
          onTap: onTap,
          hoverColor: accent.withValues(alpha: .17),
          focusColor: accent.withValues(alpha: .22),
          child: child,
        ),
      ),
    ),
  );
}

class _GatheredSeal extends StatelessWidget {
  const _GatheredSeal({required this.count, required this.compact});
  final int count;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final title = Text(
      '十四天书',
      style: TextStyle(
        color: atlasGold,
        fontSize: compact ? 15 : 19,
        letterSpacing: compact ? 1 : 2.5,
      ),
    );
    final total = Text(
      '$count / 14',
      style: TextStyle(
        color: atlasPaper,
        fontSize: compact ? 16 : 23,
        fontWeight: FontWeight.w600,
      ),
    );
    if (compact) {
      return DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: atlasGold.withValues(alpha: .8)),
          borderRadius: BorderRadius.circular(30),
          color: atlasInk,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [title, const SizedBox(width: 15), total],
        ),
      );
    }
    return CustomPaint(
      painter: _SealPainter(count),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.auto_stories_outlined, color: atlasGold, size: 27),
          const SizedBox(height: 4),
          title,
          total,
        ],
      ),
    );
  }
}

class _SealPainter extends CustomPainter {
  const _SealPainter(this.count);
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final brush = Paint()..color = const Color(0xff102d2f);
    canvas.drawCircle(center, 74, brush);
    brush.style = PaintingStyle.stroke;
    for (final radius in [74.0, 65.0, 61.0]) {
      canvas.drawCircle(
        center,
        radius,
        brush..color = atlasGold.withValues(alpha: radius == 61 ? .28 : .68),
      );
    }
    const span = math.pi * 2 / 14;
    for (int i = 0; i < 14; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 69.5),
        -math.pi / 2 + span * i + .024,
        span - .048,
        false,
        brush
          ..strokeWidth = 4.5
          ..color = i < count ? atlasGold : const Color(0xff406361),
      );
    }
  }

  @override
  bool shouldRepaint(_SealPainter oldDelegate) => count != oldDelegate.count;
}
