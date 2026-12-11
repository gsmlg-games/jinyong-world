import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app_game_core/app_game_core.dart';
import 'package:app_game_engine/app_game_engine.dart';
import 'package:app_game_storage/app_game_storage.dart';
import 'package:app_game_widget/app_game_widget.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.content,
    required this.readSave,
    required this.writeSave,
  });

  final WorldContent content;
  final Future<String?> Function() readSave;
  final Future<void> Function(String) writeSave;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameState _state = GameState.initial(widget.content);
  late final JianghuMap _game = JianghuMap(
    content: widget.content,
    state: _state,
    onLocationTap: _travel,
  );
  bool _mapVisible = true;
  bool _busy = false;
  BattleTactic _tactic = BattleTactic.balanced;
  String _lastMessage = '初入江湖，先到村落打听消息。';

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
      _lastMessage = transition.message;
    });
    _game.pauseEngine();
  }

  void _showMap() {
    setState(() => _mapVisible = true);
    _game.resumeEngine();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await widget.writeSave(encodeGameSave(_state, _tactic));
      if (mounted) _notice('当前进度已保存到本机。');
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
        _lastMessage = '已读取存档，可以继续旅程。';
        _mapVisible = true;
      });
      _game.resumeEngine();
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
    final choice = await showDialog<StoryChoice>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(event.title),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(event.text, style: const TextStyle(height: 1.8)),
                const SizedBox(height: 24),
                for (final option in event.choices)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: OutlinedButton(
                      onPressed: choiceAvailable(option, _state)
                          ? () => Navigator.of(context).pop(option)
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          option.encounterId == null
                              ? option.text
                              : '${option.text} · 自动交锋',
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
    setState(() {
      _state = transition.state;
      _game.state = _state;
      _lastMessage = transition.message;
    });
    if (transition.battle case final report?) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => BattleDialog(report: report),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = widget.content.locations.firstWhere(
      (item) => item.id == _state.locationId,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('金庸群侠世界', style: TextStyle(letterSpacing: 2)),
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
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: Wrap(
                spacing: 18,
                runSpacing: 8,
                children: [
                  Text('查内姆 · ${location.name}'),
                  Text('气血 ${_state.hp} / ${_state.maxHp}'),
                  Text('天书 ${_state.books.length}'),
                  Text('江湖行动 ${_state.turn}'),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  Offstage(offstage: !_mapVisible, child: _mapView()),
                  if (!_mapVisible) _sceneView(location),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: const Color(0xff071a1a),
              child: Text(
                _lastMessage,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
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
      final wide = constraints.maxWidth >= 850;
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
      for (final place in widget.content.locations)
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
                    title: Text(event.title),
                    subtitle:
                        eventAvailability(event, _state) == Availability.locked
                        ? Text(event.lockedReason)
                        : null,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _busy ? null : () => _openEvent(event),
                  ),
                ),
              ),
            if (_state.books.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                '已获天书：${_state.books.map((id) => widget.content.bookTitles[id] ?? id).join('、')}',
                style: const TextStyle(color: Color(0xffd7bc85)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
