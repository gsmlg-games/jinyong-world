import 'dart:math' as math;

import 'package:app_game_core/app_game_core.dart';
import 'package:material_ui/material_ui.dart';

import '../player/player_portrait.dart';

part 'opening_effects.dart';
part 'opening_books.dart';

const _gold = Color(0xffffda91);
const _paper = Color(0xfffff4db);
const _ink = Color(0xff06201f);
const _duration = Duration(seconds: 20);

// Each still is the fully revealed frame used for reduced motion.
enum _Shot {
  rain(2.6),
  river(6.8),
  binding(12),
  mission(17);

  const _Shot(this.still);
  final double still;

  static _Shot at(double seconds) => switch (seconds) {
    < 4.5 => rain,
    < 9 => river,
    < 13.5 => binding,
    _ => mission,
  };
}

double _fade(double time, double from, double to) =>
    Curves.easeInOut.transform(((time - from) / (to - from)).clamp(0.0, 1.0));

/// A presentation of the already saved hero. No actions or rewards are issued.
class OpeningScene extends StatefulWidget {
  const OpeningScene({
    super.key,
    required this.player,
    required this.campaign,
    required this.onFinished,
  });

  final PlayerProfile player;
  final Campaign campaign;
  final VoidCallback onFinished;

  @override
  State<OpeningScene> createState() => _OpeningSceneState();
}

class _OpeningSceneState extends State<OpeningScene>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: _duration,
    upperBound: _duration.inSeconds.toDouble(),
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_onStatus);
  late final AppLifecycleListener _lifecycle;
  bool? _reducedMotion;
  bool _paused = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _clock.stop(),
      onShow: _playIfEnabled,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reducedMotion == null) {
      for (final scene in [
        'river_valley',
        'binding_seal',
        'book_scrolls',
        'home',
      ]) {
        precacheImage(AssetImage('assets/scenes/$scene.webp'), context);
      }
    }
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (_reducedMotion == reduced) return;
    _reducedMotion = reduced;
    if (reduced) {
      _clock.value = _Shot.at(_clock.value).still;
    } else {
      _playIfEnabled();
    }
  }

  void _playIfEnabled() {
    if (!_paused && !_finished && _reducedMotion == false) _clock.forward();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _finish();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    _clock.stop();
    widget.onFinished();
  }

  void _toggle() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _clock.stop();
    } else {
      _playIfEnabled();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _ink,
    body: AnimatedBuilder(
      animation: _clock,
      builder: (context, _) {
        final time = _clock.value;
        final shot = _Shot.at(time);
        return Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(child: _Landscape(time)),
            SafeArea(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (shot == _Shot.binding)
                    _BindingPortrait(time, widget.player),
                  if (shot == _Shot.mission)
                    _BookMission(time, widget.campaign)
                  else
                    _Narration(time, shot, widget.player),
                  Align(alignment: Alignment.topCenter, child: _controls(shot)),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _controls(_Shot shot) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 8, 10, 0),
    child: Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            heightFactor: 1,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                spacing: 10,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xffe8a077)),
                      color: const Color(0xff9d3223),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      '序',
                      style: TextStyle(color: _paper, fontSize: 17),
                    ),
                  ),
                  const Text(
                    '一页入江湖',
                    style: TextStyle(
                      fontSize: 17,
                      letterSpacing: 3,
                      color: _paper,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (_reducedMotion!)
          TextButton(
            onPressed: shot == _Shot.mission
                ? _finish
                : () => _clock.value = _Shot.values[shot.index + 1].still,
            style: TextButton.styleFrom(foregroundColor: _gold),
            child: Text(shot == _Shot.mission ? '进入小筑' : '下一幕'),
          )
        else
          IconButton(
            tooltip: _paused ? '继续播放' : '暂停开场',
            onPressed: _toggle,
            color: _paper,
            icon: Icon(
              _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            ),
          ),
        if (!_reducedMotion! || shot != _Shot.mission)
          TextButton.icon(
            onPressed: _finish,
            style: TextButton.styleFrom(foregroundColor: _paper),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.skip_next_rounded, size: 19),
            label: const Text('跳过开场'),
          ),
      ],
    ),
  );
}

class _Narration extends StatelessWidget {
  const _Narration(this.time, this.shot, this.player);

  final double time;
  final _Shot shot;
  final PlayerProfile player;

  @override
  Widget build(BuildContext context) {
    final binding = time < 11 ? '正在绑定' : '绑定成功';
    final (title, line, start, end) = switch (shot) {
      _Shot.rain => ('深夜，我翻到旧书的最后一页。', '窗外的雨声里，忽然混进了画中的桨声。', 0.0, 4.5),
      _Shot.river => ('船还在，窗外的万家灯火却不见了。', '我竟穿越到了书里的武侠世界。', 4.5, 9.0),
      _Shot.binding => (
        '天书收集系统',
        renderPlayerText('$binding  ·  {charname}{honorific}', player),
        9.0,
        13.5,
      ),
      _Shot.mission => throw StateError('The mission has its own caption.'),
    };
    final enter = _fade(time, start, start + .65);
    final font = (MediaQuery.sizeOf(context).height * .032).clamp(16.0, 27.0);
    return Align(
      alignment: const Alignment(0, .81),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Opacity(
          opacity: enter * (1 - _fade(time, end - .5, end)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 7,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: _gold,
                    fontSize: shot == _Shot.binding ? font * 1.48 : font,
                    letterSpacing: shot == _Shot.binding ? 6 : 2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  line,
                  style: TextStyle(
                    color: _paper,
                    fontSize: font * .93,
                    letterSpacing: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
