import 'package:app_game_core/app_game_core.dart';
import 'package:app_game_storage/app_game_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../player/player_screen.dart';
import 'game_screen.dart';
import 'main_menu.dart';
import 'opening_scene.dart';

typedef _Journey = ({GameState state, BattleTactic tactic});

/// Local sign-in. Creation is committed only after the initial save succeeds.
class JourneyScreen extends StatefulWidget {
  const JourneyScreen({
    super.key,
    required this.content,
    required this.readSave,
    required this.writeSave,
  });

  final WorldContent content;
  final Future<String?> Function() readSave;
  final Future<void> Function(String) writeSave;

  @override
  State<JourneyScreen> createState() => _JourneyScreenState();
}

enum _Page { reading, menu, create, browse, opening, playing, exit }

class _JourneyScreenState extends State<JourneyScreen> {
  _Page _page = _Page.reading;
  _Journey? _journey;
  bool _busy = false;
  String? _readError;

  @override
  void initState() {
    super.initState();
    _readSlot();
  }

  Future<void> _readSlot({bool enter = false}) async {
    setState(() {
      _page = _Page.reading;
      _journey = null;
      _readError = null;
    });
    try {
      final save = await widget.readSave();
      if (!mounted) return;
      _journey = save == null ? null : decodeGameSave(save, widget.content);
      setState(() {
        if (enter && save == null) _readError = '本机还没有存档。';
        _page = enter && save != null ? _Page.playing : _Page.menu;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _readError = error is FormatException
            ? '无法读取存档：${error.message}'
            : '存档读取失败，请检查本机存储。';
        _page = _Page.menu;
      });
    }
  }

  Future<void> _create(PlayerProfile player) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      // Recheck before writing, including saves created in another tab.
      final previous = await widget.readSave();
      if (!mounted) return;
      if (previous != null) {
        final replace = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('覆盖本机存档？'),
            content: const Text('本机只有一个存档位。进入江湖将替换原角色和全部进度。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('确认覆盖'),
              ),
            ],
          ),
        );
        if (!mounted || replace != true) return;
      }
      final state = GameState.initial(widget.content, player: player);
      const tactic = BattleTactic.balanced;
      await widget.writeSave(encodeGameSave(state, tactic));
      if (!mounted) return;
      setState(() {
        _journey = (state: state, tactic: tactic);
        // The standalone prologue has no book campaigns to introduce.
        _page = widget.content.campaign == null ? _Page.playing : _Page.opening;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法保存新角色，请检查本机存储后重试。')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? get _savedLocation {
    final state = _journey?.state;
    if (state == null) return null;
    final campaign = widget.content.campaign;
    final stage = campaign?.stageOf(state);
    if (campaign != null && stage != null) {
      return '终章 · ${campaign.scenes[stage]!.title}';
    }
    return widget.content.locationById(state.locationId)!.name;
  }

  @override
  Widget build(BuildContext context) => switch (_page) {
    _Page.reading => const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    ),
    _Page.menu => MainMenu(
      player: _journey?.state.player,
      error: _readError,
      onNew: () {
        if (widget.content.campaign != null) {
          precacheImage(
            const AssetImage('assets/scenes/rainy_night.webp'),
            context,
          );
        }
        setState(() => _page = _Page.create);
      },
      onContinue: _journey == null && _readError == null
          ? null
          : () => _readSlot(enter: true),
      onBrowse: () => setState(() => _page = _Page.browse),
      onExit: () {
        setState(() {
          _journey = null;
          _page = _Page.exit;
        });
        if (!kIsWeb) SystemNavigator.pop();
      },
    ),
    _Page.exit => Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('已退出游戏', style: TextStyle(fontSize: 24)),
            const SizedBox(height: 12),
            if (kIsWeb) const Text('现在可以关闭此标签页。'),
            TextButton(onPressed: _readSlot, child: const Text('返回主菜单')),
          ],
        ),
      ),
    ),
    _Page.browse => PlayerScreen(
      player: _journey?.state.player ?? PlayerProfile(),
      savedLocation: _savedLocation,
      browse: true,
      onSubmit: (_) => _readSlot(),
    ),
    _Page.create => AbsorbPointer(
      absorbing: _busy,
      child: PlayerScreen(
        player: PlayerProfile(),
        busy: _busy,
        onSubmit: _create,
        onCancel: _readSlot,
      ),
    ),
    _Page.opening || _Page.playing => AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 350),
      // Keep the final painted frame opaque underneath the arriving scene.
      transitionBuilder: (child, animation) => child is OpeningScene
          ? child
          : FadeTransition(opacity: animation, child: child),
      child: _page == _Page.opening
          ? OpeningScene(
              player: _journey!.state.player,
              campaign: widget.content.campaign!,
              onFinished: () => setState(() => _page = _Page.playing),
            )
          : GameScreen(
              content: widget.content,
              readSave: widget.readSave,
              writeSave: widget.writeSave,
              initialState: _journey!.state,
              initialTactic: _journey!.tactic,
              onExit: _readSlot,
            ),
    ),
  };
}
