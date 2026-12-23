import 'dart:async';
import 'dart:math' as math;

import 'package:app_game_core/app_game_core.dart';
import 'package:material_ui/material_ui.dart';

import '../player/player_portrait.dart';
import 'graph_canvas.dart';

const _crimson = Color(0xffa34231);

class FinaleScene extends StatelessWidget {
  const FinaleScene({
    super.key,
    required this.stage,
    required this.campaign,
    required this.state,
    required this.tactic,
    required this.onTactic,
    required this.onAdvance,
  });
  final FinaleStage stage;
  final Campaign campaign;
  final GameState state;
  final BattleTactic tactic;
  final ValueChanged<BattleTactic> onTactic;
  final VoidCallback onAdvance;

  @override
  Widget build(BuildContext context) {
    final scene = campaign.scenes[stage]!;
    final isBattle =
        stage == FinaleStage.tournament || stage == FinaleStage.showdown;
    final ending = stage == FinaleStage.ending;
    final subtitle = switch (stage) {
      FinaleStage.tournament => '华山之巅  /  一对一车轮战',
      FinaleStage.departure => '竹溪小筑  /  准备离开世界',
      FinaleStage.showdown => '归舟渡口  /  一人对阵天下英雄',
      FinaleStage.ending => '十四天书齐聚  /  全剧终',
    };
    return LayoutBuilder(
      builder: (context, bounds) {
        final wide =
            bounds.maxWidth >= 820 ||
            (bounds.maxWidth >= 640 && bounds.maxHeight < 500);
        final panel = Container(
          padding: EdgeInsets.symmetric(
            horizontal: wide ? 34 : 22,
            vertical: 24,
          ),
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    color: _crimson,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    child: Text(
                      '终章 · ${['一', '二', '三', '四'][stage.index]}',
                      style: const TextStyle(
                        fontSize: 13,
                        letterSpacing: 1,
                        color: atlasPaper,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  for (int i = 0; i < 4; i++)
                    Container(
                      margin: const EdgeInsets.only(right: 5),
                      width: 25,
                      height: 2,
                      color: i <= stage.index
                          ? atlasGold
                          : const Color(0xff50645f),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                scene.title,
                style: TextStyle(
                  color: atlasPaper,
                  letterSpacing: 7,
                  fontSize: wide ? 40 : 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: atlasGold,
                  fontSize: 15,
                  letterSpacing: 1.3,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                renderPlayerText(scene.text, state.player),
                style: const TextStyle(
                  color: atlasPaper,
                  height: 1.85,
                  fontSize: 16,
                ),
              ),
              if (isBattle) ...[
                const SizedBox(height: 18),
                Text(
                  campaign.heroes.map((h) => h.name).join('  ·  '),
                  style: const TextStyle(color: atlasTeal, height: 1.7),
                ),
                const SizedBox(height: 10),
                Text(
                  stage == FinaleStage.tournament
                      ? '七场连战，气血沿用。若败，从首擂再战。'
                      : '七人同时出阵。若败，只需重试此战。',
                  style: const TextStyle(color: atlasMuted, height: 1.6),
                ),
                const Divider(height: 30, color: Color(0x666f8c84)),
                Text(
                  '战前方针    气血 ${state.hp} / ${state.maxHp}',
                  style: const TextStyle(color: atlasGold, fontSize: 15),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final option in BattleTactic.values)
                      ChoiceChip(
                        label: Text(battleTacticLabel(option)),
                        selected: option == tactic,
                        onSelected: (_) => onTactic(option),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  battleTacticDescription(tactic),
                  style: const TextStyle(color: atlasMuted),
                ),
              ] else if (ending) ...[
                const SizedBox(height: 22),
                Text(
                  '${state.player.name}   ·   十四卷全   ·   江湖行动 ${state.turn}',
                  style: const TextStyle(color: atlasTeal),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                key: ValueKey('advance-${stage.name}'),
                style: FilledButton.styleFrom(
                  backgroundColor: atlasGold,
                  foregroundColor: atlasInk,
                  minimumSize: const Size(180, 50),
                  shape: BeveledRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                onPressed: onAdvance,
                icon: Icon(
                  isBattle
                      ? Icons.sports_martial_arts
                      : ending
                      ? Icons.home_outlined
                      : Icons.sailing_outlined,
                ),
                label: Text(
                  scene.action,
                  style: const TextStyle(
                    letterSpacing: 1,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              stage == FinaleStage.departure
                  ? 'assets/scenes/home.webp'
                  : 'assets/scenes/mountains.webp',
              fit: BoxFit.cover,
              alignment: Alignment.centerLeft,
            ),
            if (wide) ...[
              Align(
                alignment: const Alignment(-.89, 1),
                child: SizedBox(
                  width: bounds.maxWidth * .45,
                  height: bounds.maxHeight * .85,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: PlayerPortrait(player: state.player),
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0x100c2424),
                      Color(0x300b2326),
                      Color(0xf4092122),
                      Color(0xff081e21),
                    ],
                    stops: [0, .25, .53, 1],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: bounds.maxWidth * .55,
                  child: SingleChildScrollView(
                    key: ValueKey(stage),
                    child: Center(child: panel),
                  ),
                ),
              ),
            ] else
              SingleChildScrollView(
                key: ValueKey(stage),
                child: Column(
                  children: [
                    SizedBox(
                      height: math.min(bounds.maxHeight * .32, 245),
                      child: PlayerPortrait(player: state.player),
                    ),
                    Container(
                      constraints: BoxConstraints(
                        minHeight: bounds.maxHeight * .68,
                      ),
                      color: const Color(0xf40a2224),
                      alignment: Alignment.topCenter,
                      child: panel,
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A replay only moves a cursor over the immutable report. The rule action
/// was settled exactly once before this dialog was opened.
class ArenaPlayback extends StatefulWidget {
  const ArenaPlayback({
    super.key,
    required this.report,
    required this.player,
    required this.maxHp,
  });
  final ArenaReport report;
  final PlayerProfile player;
  final int maxHp;

  @override
  State<ArenaPlayback> createState() => _ArenaPlaybackState();
}

class _ArenaPlaybackState extends State<ArenaPlayback> {
  Timer? _timer;
  bool _fast = false;
  bool _paused = false;
  int _cursor = 0;

  ArenaReport get _report => widget.report;
  bool get _done => _cursor >= _report.rounds.length;

  void _schedule() {
    _timer?.cancel();
    if (_done || _paused) return;
    _timer = Timer.periodic(Duration(milliseconds: _fast ? 270 : 1050), (
      timer,
    ) {
      setState(() => _cursor++);
      if (_done) timer.cancel();
    });
  }

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final round = _cursor == 0 ? null : _report.rounds[_cursor - 1];
    final target = round?.targetIndex ?? 0;
    final roster = _report.heroes;
    final hp = round?.playerHp ?? widget.maxHp;
    final score = round?.heroHp.where((value) => value == 0).length ?? 0;
    return PopScope(
      canPop: _done,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
        backgroundColor: atlasInk,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xccba995d)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 790, maxHeight: 620),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _report.melee
                              ? '独战天下 · 一对七'
                              : '武林大会 · 第 ${target + 1} 擂',
                          style: const TextStyle(
                            fontSize: 21,
                            color: atlasGold,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      '已胜 $score / ${roster.length}',
                      style: const TextStyle(color: atlasTeal),
                    ),
                  ],
                ),
              ),
              LinearProgressIndicator(
                value: _done ? 1 : _cursor / _report.rounds.length,
                color: atlasGold,
                backgroundColor: const Color(0xff294748),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 62,
                          height: 78,
                          child: PlayerPortrait(player: widget.player),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.player.name}  ·  ${battleTacticLabel(_report.tactic)}',
                                style: const TextStyle(color: atlasPaper),
                              ),
                              const SizedBox(height: 6),
                              _HealthBar(hp, widget.maxHp, atlasTeal),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, bounds) {
                        final columns = bounds.maxWidth > 510 ? 4 : 2;
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (i, hero) in roster.indexed)
                              SizedBox(
                                width: (bounds.maxWidth + 8) / columns - 8,
                                child: _hero(
                                  hero,
                                  round?.heroHp[i] ?? hero.hp,
                                  active: _report.melee || i == target,
                                  hit: round?.incoming[i] ?? 0,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    if (_done)
                      Text(
                        _report.won ? '胜负已分 · 获胜' : '惜败 · 已调息，可再战',
                        style: const TextStyle(color: atlasGold, fontSize: 19),
                      ),
                    if (round != null)
                      for (final item
                          in _report.rounds.take(_cursor).toList().reversed)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            item.text,
                            style: TextStyle(
                              height: 1.6,
                              color: item == round ? atlasPaper : atlasMuted,
                            ),
                          ),
                        )
                    else
                      const Text(
                        '凝神静气，等待交锋。',
                        style: TextStyle(color: atlasMuted),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: _done
                      ? [
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _cursor = 0;
                                _paused = false;
                              });
                              _schedule();
                            },
                            child: const Text('重看战报'),
                          ),
                          FilledButton(
                            key: const ValueKey('leave-arena'),
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              _report.won
                                  ? (_report.melee ? '踏上归途' : '下山辞行')
                                  : '调整方针',
                            ),
                          ),
                        ]
                      : [
                          TextButton(
                            onPressed: () {
                              setState(() => _paused = !_paused);
                              _schedule();
                            },
                            child: Text(_paused ? '继续' : '暂停'),
                          ),
                          TextButton(
                            onPressed: () {
                              setState(() => _fast = !_fast);
                              _schedule();
                            },
                            child: Text(_fast ? '正常速度' : '加速'),
                          ),
                          FilledButton(
                            onPressed: () {
                              _timer?.cancel();
                              setState(() => _cursor = _report.rounds.length);
                            },
                            child: const Text('查看结果'),
                          ),
                        ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(
    ArenaHero hero,
    int hp, {
    required bool active,
    required int hit,
  }) {
    final color = hp == 0
        ? atlasMuted
        : active
        ? atlasGold
        : const Color(0xff7f9b9b);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: active && hp > 0
            ? const Color(0xff323f38)
            : const Color(0xff142f30),
        border: Border.all(color: color.withValues(alpha: active ? .7 : .18)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  hero.name,
                  style: TextStyle(color: color),
                  maxLines: 1,
                ),
              ),
              Text(
                hp == 0
                    ? '退阵'
                    : hit > 0
                    ? '出招 $hit'
                    : active
                    ? '在阵'
                    : '候擂',
                style: TextStyle(color: color, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _HealthBar(hp, hero.hp, color),
        ],
      ),
    );
  }
}

class _HealthBar extends StatelessWidget {
  const _HealthBar(this.hp, this.maxHp, this.color);
  final int hp;
  final int maxHp;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: LinearProgressIndicator(
          color: color,
          value: hp / maxHp,
          backgroundColor: const Color(0xff081a1c),
        ),
      ),
      const SizedBox(width: 8),
      Text('$hp / $maxHp', style: TextStyle(fontSize: 12, color: color)),
    ],
  );
}
