import 'dart:math' as math;

import 'package:app_game_core/app_game_core.dart';
import 'package:material_ui/material_ui.dart';

import 'graph_canvas.dart';

part 'atlas_overview.dart';
part 'atlas_chapter.dart';

/// Inspecting the graph never commits game actions. A confirmed destination is
/// returned to the scene, which rechecks travel and opens its normal event UI.
class StoryAtlas extends StatefulWidget {
  const StoryAtlas({super.key, required this.content, required this.state});

  final WorldContent content;
  final GameState state;

  @override
  State<StoryAtlas> createState() => _StoryAtlasState();
}

class _StoryAtlasState extends State<StoryAtlas> {
  late final Campaign _campaign = widget.content.campaign!;
  late final int _count = _campaign.completedBooks(widget.state);
  late final FinaleStage? _stage = _campaign.stageOf(widget.state);
  late final StoryEvent? _intro = nextPrologueEvent(
    widget.content,
    widget.state,
  );
  StoryLine? _story;
  int _selected = 0;

  void _select(StoryLine? story) {
    setState(() {
      _story = story;
      final route = story?.chosenRoute(widget.state);
      _selected = route == null
          ? 0
          : story!.completed(widget.state)
          ? 3
          : story.routes.indexOf(route) + 1;
    });
  }

  void _inspect(int index) => setState(() => _selected = index);

  void _back() {
    if (_story == null) {
      Navigator.pop(context);
    } else {
      _select(null);
    }
  }

  void _stageInfo(FinaleStage phase) {
    final scene = _campaign.scenes[phase]!;
    final completed = _stage != null && _stage.index > phase.index;
    final available = _stage == phase;
    final hint = switch (phase) {
      FinaleStage.tournament => '集齐十四本天书后，七位守卷人依次登擂。主角单人迎战，每一场的余血带入下一场。',
      FinaleStage.departure => '赢下武林大会后，收拾行囊，向这片江湖告别。出发时会恢复全部气血，备战最后一役。',
      FinaleStage.showdown => '启程前，七位守卷人将同时结阵。主角独自迎战，所有仍在阵中的对手都将出手。',
      FinaleStage.ending => '独自击败天下英雄后，归途开启，故事完结。',
    };
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: atlasInk,
        title: Text(scene.title, style: const TextStyle(color: atlasGold)),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 380,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  completed
                      ? '已完成'
                      : available
                      ? '当前进度'
                      : _stage == null
                      ? '尚缺 ${14 - _count} 本天书'
                      : '请先完成前一节点',
                  style: const TextStyle(color: atlasTeal),
                ),
                const SizedBox(height: 12),
                Text(hint, style: const TextStyle(height: 1.8)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('返回图谱'),
          ),
          if (available)
            FilledButton(
              onPressed: () {
                Navigator.pop(dialog);
                Navigator.pop(context);
              },
              child: const Text('回到终章'),
            ),
        ],
      ),
    );
  }

  String _place(StoryEvent e) =>
      widget.content.locationById(e.locationId)!.name;

  void _follow(StoryEvent event) => Navigator.pop(context, event);

  @override
  Widget build(BuildContext context) {
    final story = _story;
    return PopScope<StoryEvent>(
      canPop: story == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _story != null) _select(null);
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/scenes/mountains.webp',
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xf806191f),
                    Color(0xe8092128),
                    Color(0xcf092629),
                  ],
                ),
              ),
            ),
            const CustomPaint(painter: AtlasGrid()),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final narrow = bounds.maxWidth < 680;
                  final short = bounds.maxHeight < 480;
                  return Column(
                    children: [
                      _header(narrow, short),
                      Expanded(
                        child: story == null
                            ? _overview(narrow)
                            : _chapter(story, narrow, short),
                      ),
                      if (story == null) _footer(narrow, short),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(bool narrow, bool short) => Container(
    height: short
        ? 48
        : narrow
        ? 60
        : 74,
    padding: EdgeInsets.symmetric(horizontal: narrow ? 4 : 18),
    decoration: const BoxDecoration(
      color: Color(0xde0b2328),
      border: Border(bottom: BorderSide(color: Color(0x667db3a6))),
    ),
    child: Row(
      children: [
        IconButton(
          tooltip: _story == null ? '返回游戏' : '返回总览',
          onPressed: _back,
          icon: const Icon(Icons.arrow_back_rounded, color: atlasPaper),
        ),
        if (!narrow) ...[
          const SizedBox(width: 8),
          const Icon(Icons.account_tree_outlined, color: atlasGold, size: 22),
          const SizedBox(width: 12),
        ],
        if (_story == null || !narrow)
          Text(
            '天书脉络',
            style: TextStyle(
              fontSize: narrow ? 18 : 21,
              letterSpacing: 2,
              color: atlasPaper,
              fontWeight: FontWeight.w600,
            ),
          ),
        if (_story case final story?) ...[
          if (!narrow)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Icon(Icons.chevron_right, color: atlasMuted, size: 18),
            ),
          Expanded(
            child: Text(
              story.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: atlasGold,
                fontSize: narrow ? 17 : 20,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ],
        if (_story == null) const Spacer(),
        if (!narrow && _story == null)
          for (int i = 0; i < 14; i++)
            Container(
              margin: const EdgeInsets.only(right: 4),
              height: 14,
              width: 6,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(1),
                color: _campaign.stories[i].completed(widget.state)
                    ? atlasGold
                    : const Color(0xff345154),
              ),
            ),
        if (_story == null || !narrow) ...[
          const SizedBox(width: 12),
          Text(
            '已获 $_count / 14',
            style: const TextStyle(color: atlasGold, fontSize: 15),
          ),
          const SizedBox(width: 12),
        ],
        if (_story case final story?)
          for (final offset in [-1, 1])
            IconButton(
              tooltip: offset < 0 ? '上一本' : '下一本',
              onPressed: () {
                final books = _campaign.stories;
                _select(books[(books.indexOf(story) + offset) % books.length]);
              },
              icon: Icon(
                offset < 0 ? Icons.chevron_left : Icons.chevron_right,
                color: atlasGold,
              ),
            ),
      ],
    ),
  );

  Widget _footer(bool narrow, bool short) {
    final intro = _intro;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: narrow ? 8 : 24,
        vertical: short ? 1 : 7,
      ),
      decoration: const BoxDecoration(
        color: Color(0xed0a2225),
        border: Border(top: BorderSide(color: Color(0x6664918c))),
      ),
      child: Row(
        children: [
          if (!narrow) ...[
            _legend(Icons.radio_button_unchecked, '待寻访', atlasMuted),
            _legend(Icons.adjust, '进行中', atlasTeal),
            _legend(Icons.check_circle_outline, '已获书', atlasGold),
          ],
          Expanded(
            child: Align(
              alignment: narrow ? Alignment.center : Alignment.centerRight,
              child: intro != null
                  ? TextButton.icon(
                      key: const ValueKey('follow-prologue'),
                      onPressed: () => _follow(intro),
                      icon: const Icon(Icons.near_me_outlined, size: 18),
                      style: TextButton.styleFrom(foregroundColor: atlasGold),
                      label: FittedBox(
                        child: Text('推进序章 · ${_place(intro)} · ${intro.title}'),
                      ),
                    )
                  : _stage != null
                  ? TextButton.icon(
                      onPressed: _back,
                      icon: const Icon(Icons.arrow_forward),
                      label: Text('回到终章 · ${_campaign.scenes[_stage]!.title}'),
                    )
                  : const Padding(
                      padding: EdgeInsets.symmetric(vertical: 9),
                      child: Text(
                        '点选书卷查看分支，拖动画布或缩放探索',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: atlasMuted, fontSize: 13),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(IconData icon, String text, Color color) => Padding(
    padding: const EdgeInsets.only(right: 18),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(color: color, fontSize: 13)),
      ],
    ),
  );
}
