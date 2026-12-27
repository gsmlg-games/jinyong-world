import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app_game_core/app_game_core.dart';
import 'package:app_game_engine/app_game_engine.dart';
import 'package:app_game_storage/app_game_storage.dart';
import 'package:app_game_widget/app_game_widget.dart';

import '../player/player_screen.dart';
import '../story/finale_scene.dart';
import '../story/story_atlas.dart';
import 'home_scene.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.content,
    required this.initialState,
    required this.initialTactic,
    required this.onExit,
    required this.readSave,
    required this.writeSave,
  });

  final WorldContent content;
  final GameState initialState;
  final BattleTactic initialTactic;
  final VoidCallback onExit;
  final Future<String?> Function() readSave;
  final Future<void> Function(String) writeSave;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameState _state = widget.initialState;
  late final JianghuMap _game = JianghuMap(
    content: widget.content,
    state: _state,
    onLocationTap: _travel,
  );
  bool _mapVisible = false;
  bool _busy = false;
  StoryEvent? _followUp;
  late BattleTactic _tactic = widget.initialTactic;
  late String _lastMessage = _arrivalMessage();

  String _arrivalMessage() {
    if (_state.locationId != 'home') return '已读取存档，可以继续旅程。';
    if (_state.turn == 0 && widget.content.campaign != null) {
      return '天书收集系统已绑定。完成十四本天书的故事，找到回家的路。先看看书案上的密函。';
    }
    return _state.completedEvents.contains('home_letter')
        ? '出门沿溪而下，便是溪山村。'
        : '这是你在江湖中的家。书案上有一封写给你的密函。';
  }

  String _render(String text) => renderPlayerText(text, _state.player);

  Future<void> _openAtlas() async {
    if (_busy) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (_mapVisible) _game.pauseEngine();
    final event = await Navigator.of(context).push<StoryEvent>(
      MaterialPageRoute(
        builder: (_) => StoryAtlas(content: widget.content, state: _state),
      ),
    );
    if (!mounted) return;
    if (_mapVisible) _game.resumeEngine();
    if (event != null) await _visit(event);
  }

  Future<void> _visit(StoryEvent event) async {
    if (_busy) return;
    if (_state.locationId != event.locationId) {
      _travel(event.locationId);
      if (_state.locationId != event.locationId) return;
    } else if (_mapVisible) {
      setState(() => _mapVisible = false);
      _game.pauseEngine();
    }
    await _openEvent(event);
  }

  Future<void> _advance(FinaleStage stage) async {
    if (_busy) return;
    if (stage == FinaleStage.ending) {
      await _save(exit: true);
      return;
    }
    final result = reduceGame(
      _state,
      AdvanceFinale(stage, tactic: _tactic),
      widget.content,
    );
    if (!result.accepted) {
      _notice(result.message);
      return;
    }
    if (result.arena case final report?) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => ArenaPlayback(
          report: report,
          player: _state.player,
          maxHp: _state.maxHp,
        ),
      );
      if (!mounted) return;
    }
    // Keep the previous HUD visible until playback ends so the new scene
    // and remaining health cannot give away the outcome.
    setState(() {
      _state = result.state;
      _game.state = _state;
      _lastMessage = result.message;
    });
  }

  Future<void> _dress() async {
    final player = await Navigator.of(context).push<PlayerProfile>(
      MaterialPageRoute(
        builder: (context) => PlayerScreen(
          player: _state.player,
          wardrobe: true,
          onSubmit: (player) => Navigator.pop(context, player),
          onCancel: () => Navigator.pop(context),
        ),
      ),
    );
    if (!mounted || player == null) return;
    final transition = reduceGame(
      _state,
      ChangeAppearance(player),
      widget.content,
    );
    setState(() {
      _state = transition.state;
      _game.state = _state;
      _lastMessage = transition.message;
    });
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _travel(String id) {
    if (_busy) return;
    final transition = reduceGame(_state, TravelTo(id), widget.content);
    if (!transition.accepted) {
      _notice(transition.message);
      return;
    }
    setState(() {
      _state = transition.state;
      _game.state = _state;
      _mapVisible = false;
      _followUp = null;
      _lastMessage = transition.message;
    });
    _game.pauseEngine();
  }

  void _showMap() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _mapVisible = true);
    _game.resumeEngine();
  }

  Future<void> _save({bool exit = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.writeSave(encodeGameSave(_state, _tactic));
      if (!mounted) return;
      if (exit) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..removeCurrentSnackBar();
        widget.onExit();
      } else {
        _notice('当前进度已保存到本机。');
      }
    } catch (_) {
      if (mounted) _notice('存档写入失败，请检查本机存储后重试。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final source = await widget.readSave();
      if (!mounted) return;
      if (source == null) {
        _notice('本机还没有存档。');
        return;
      }
      final restored = decodeGameSave(source, widget.content);
      setState(() {
        _state = restored.state;
        _game.state = restored.state;
        _tactic = restored.tactic;
        _lastMessage = _arrivalMessage();
        _followUp = null;
        _mapVisible =
            _state.locationId != 'home' &&
            widget.content.campaign?.stageOf(_state) == null;
      });
      if (_mapVisible) {
        _game.resumeEngine();
      } else {
        _game.pauseEngine();
      }
      _notice('存档已读取。');
    } on FormatException catch (error) {
      if (mounted) _notice('无法读取存档：${error.message}');
    } catch (_) {
      if (mounted) _notice('存档读取失败，当前旅程保留。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openEvent(StoryEvent event) async {
    if (_busy) return;
    if (eventAvailability(event, _state) != Availability.available) {
      _notice(event.lockedReason);
      return;
    }
    final campaign = widget.content.campaign;
    final story = campaign?.storyForEvent(event.id);
    final duel = event.choices.any((option) => option.encounterId != null);
    final choice = await showDialog<StoryChoice>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          backgroundColor: const Color(0xff112f2e),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: Color(0xffb99760)),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (story != null)
                Text(
                  '《${story.title}》',
                  style: const TextStyle(
                    color: Color(0xffefd298),
                    fontSize: 15,
                  ),
                ),
              Text(_render(event.title)),
            ],
          ),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _render(event.text),
                    style: const TextStyle(height: 1.8),
                  ),
                  if (story != null && event == story.opening) ...[
                    const SizedBox(height: 16),
                    const Text(
                      '两条线索，择一追寻。',
                      style: TextStyle(color: Color(0xffefd298)),
                    ),
                  ],
                  if (duel && campaign != null) ...[
                    const SizedBox(height: 14),
                    Text('战前方针  ·  气血 ${_state.hp} / ${_state.maxHp}'),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final tactic in BattleTactic.values)
                          ChoiceChip(
                            label: Text(battleTacticLabel(tactic)),
                            selected: _tactic == tactic,
                            onSelected: (_) {
                              setState(() => _tactic = tactic);
                              refresh(() {});
                            },
                          ),
                      ],
                    ),
                    if (story != null)
                      Text(
                        campaign.partnerOf(story).completed(_state)
                            ? '${story.keeperName}认得你，可以免去切磋。'
                            : '先获《${campaign.partnerOf(story).title}》可凭旧识免战。',
                        style: const TextStyle(color: Color(0xff91cbbd)),
                      ),
                  ],
                  const SizedBox(height: 24),
                  for (final (index, option) in event.choices.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OutlinedButton(
                        onPressed: choiceAvailable(option, _state)
                            ? () => Navigator.of(context).pop(option)
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            story != null && event == story.opening
                                ? '${_render(option.text)} · ${widget.content.locationById(story.routes[index].locationId)!.name}'
                                : option.encounterId == null
                                ? _render(option.text)
                                : '${_render(option.text)} · 自动交锋',
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('暂且离开'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    final transition = reduceGame(
      _state,
      ChooseOption(event.id, choice.id, tactic: _tactic),
      widget.content,
    );
    if (!transition.accepted) {
      _notice(transition.message);
      return;
    }
    if (transition.battle case final report?) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => BattleDialog(report: report),
      );
      if (!mounted) return;
    }
    setState(() {
      _state = transition.state;
      _game.state = _state;
      _lastMessage = transition.message;
      _followUp = transition.battle?.won == false && campaign != null
          ? widget.content.eventById('village_rest')
          : story?.nextEvent(_state);
    });
    if (story != null && story.completed(_state)) {
      _notice(transition.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final campaign = widget.content.campaign;
    final stage = campaign?.stageOf(_state);
    final location = widget.content.locations.firstWhere(
      (item) => item.id == _state.locationId,
    );
    return Scaffold(
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            stage != null
                ? '终章 · ${_state.player.name}'
                : _mapVisible
                ? '江湖舆图'
                : '${_state.player.name} · ${location.name}',
            style: const TextStyle(letterSpacing: 1, color: Color(0xffefd298)),
          ),
        ),
        actions: [
          IconButton(
            tooltip: '保存进度',
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.save_outlined),
          ),
          IconButton(
            tooltip: '读取存档',
            onPressed: _busy ? null : _load,
            icon: const Icon(Icons.history),
          ),
          IconButton(
            tooltip: '保存并退出',
            onPressed: _busy ? null : () => _save(exit: true),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 2,
                children: [
                  if (_mapVisible)
                    Text('${_state.player.name} · ${location.name}'),
                  Text('气血 ${_state.hp} / ${_state.maxHp}'),
                  if (campaign == null)
                    Text('天书 ${_state.books.length}')
                  else
                    TextButton.icon(
                      key: const ValueKey('open-atlas'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xffefd298),
                        backgroundColor: const Color(0xff213c37),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: _busy ? null : _openAtlas,
                      icon: const Icon(Icons.account_tree_outlined, size: 18),
                      label: Text(
                        '天书脉络  ${campaign.completedBooks(_state)} / 14',
                      ),
                    ),
                  Text('江湖行动 ${_state.turn}'),
                ],
              ),
            ),
            if (stage != null && campaign != null)
              Expanded(
                child: AbsorbPointer(
                  absorbing: _busy,
                  child: FinaleScene(
                    key: ValueKey(stage),
                    stage: stage,
                    state: _state,
                    campaign: campaign,
                    tactic: _tactic,
                    onTactic: (tactic) => setState(() => _tactic = tactic),
                    onAdvance: () => _advance(stage),
                  ),
                ),
              )
            else ...[
              Expanded(
                child: Stack(
                  children: [
                    Offstage(
                      offstage: !_mapVisible,
                      child: TickerMode(
                        enabled: _mapVisible,
                        child: _mapView(),
                      ),
                    ),
                    if (!_mapVisible)
                      if (location.id == 'home')
                        AbsorbPointer(
                          absorbing: _busy,
                          child: HomeScene(
                            player: _state.player,
                            events: eventsAtLocation(widget.content, _state),
                            onVisit: _openEvent,
                            onLeave: _showMap,
                            onDress: _dress,
                          ),
                        )
                      else
                        _sceneView(location),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                color: const Color(0xff071a1a),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _render(_lastMessage),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!_mapVisible && _followUp != null)
                      TextButton(
                        key: const ValueKey('follow-next'),
                        onPressed: _busy ? null : () => _visit(_followUp!),
                        child: Text(
                          _followUp!.id == 'village_rest'
                              ? '回村休整'
                              : '前往${widget.content.locationById(_followUp!.locationId)!.name}',
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _mapView() => LayoutBuilder(
    builder: (context, constraints) {
      final map = ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: GameWidget<JianghuMap>(game: _game),
      );
      final places = _places();
      final wide =
          constraints.maxWidth >= 850 ||
          (constraints.maxWidth >= 600 && constraints.maxHeight < 480);
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Flex(
          direction: wide ? Axis.horizontal : Axis.vertical,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 3, child: map),
            SizedBox(width: wide ? 16 : 0, height: wide ? 0 : 12),
            Expanded(flex: wide ? 1 : 2, child: places),
          ],
        ),
      );
    },
  );

  Widget _places() => ListView(
    children: [
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('江湖去处', style: TextStyle(fontSize: 22)),
      ),
      const Text('听闻新线索，就会发现新的去处。'),
      const SizedBox(height: 16),
      // Show other destinations before the current scene on small screens.
      for (final place in [
        ...widget.content.locations.where((p) => p.id != _state.locationId),
        widget.content.locationById(_state.locationId)!,
      ])
        if (locationAvailability(place, _state) != Availability.hidden)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                key: ValueKey('travel-${place.id}'),
                contentPadding: const EdgeInsets.all(14),
                leading: Icon(
                  locationAvailability(place, _state) == Availability.locked
                      ? Icons.lock_outline
                      : Icons.place_outlined,
                ),
                title: Text(place.name),
                subtitle: Text(
                  locationAvailability(place, _state) == Availability.locked
                      ? place.lockedReason
                      : place.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: _busy ? null : () => _travel(place.id),
              ),
            ),
          ),
    ],
  );

  Widget _sceneView(Location location) {
    final events = eventsAtLocation(widget.content, _state);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _busy ? null : _showMap,
                icon: const Icon(Icons.map_outlined),
                label: const Text('返回大地图'),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [Color(0xff294c43), Color(0xff163331)],
                ),
                border: Border.all(color: const Color(0xff617461)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '江湖一隅',
                    style: TextStyle(color: Color(0xffd1bb8a)),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    location.name,
                    style: const TextStyle(fontSize: 32, letterSpacing: 4),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    location.description,
                    style: const TextStyle(height: 1.7),
                  ),
                ],
              ),
            ),
            if (events.any(
              (event) =>
                  event.choices.any((choice) => choice.encounterId != null),
            )) ...[
              const SizedBox(height: 10),
              const Text('作战方针', style: TextStyle(fontSize: 18)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final tactic in BattleTactic.values)
                    ChoiceChip(
                      label: Text(battleTacticLabel(tactic)),
                      selected: _tactic == tactic,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _tactic = tactic),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(battleTacticDescription(_tactic)),
              const SizedBox(height: 20),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('此地可访', style: TextStyle(fontSize: 22)),
            ),
            if (events.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text('此地暂时没有新的消息，可以前往其他地点。'),
              ),
            for (final event in events)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    key: ValueKey('event-${event.id}'),
                    contentPadding: const EdgeInsets.all(16),
                    leading: Icon(
                      eventAvailability(event, _state) == Availability.locked
                          ? Icons.lock_outline
                          : Icons.chat_bubble_outline,
                    ),
                    title: Text(_render(event.title)),
                    subtitle:
                        eventAvailability(event, _state) == Availability.locked
                        ? Text(event.lockedReason)
                        : _storyLabel(event),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _busy ? null : () => _openEvent(event),
                  ),
                ),
              ),
            if (_state.books.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                '已获书卷：${_state.books.map((id) => widget.content.bookTitles[id] ?? id).join('、')}',
                style: const TextStyle(color: Color(0xffd7bc85)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget? _storyLabel(StoryEvent event) {
    final story = widget.content.campaign?.storyForEvent(event.id);
    if (story == null) return null;
    return Text(
      '《${story.title}》 · ${story.keeperName} · ${event == story.opening ? '寻迹' : '收卷'}',
      style: const TextStyle(color: Color(0xffd7bc85)),
    );
  }
}
