import 'package:app_game_core/app_game_core.dart';
import 'package:material_ui/material_ui.dart';

import '../player/player_portrait.dart';

class HomeScene extends StatelessWidget {
  const HomeScene({
    super.key,
    required this.player,
    required this.events,
    required this.onVisit,
    required this.onLeave,
    required this.onDress,
  });

  final PlayerProfile player;
  final List<StoryEvent> events;
  final ValueChanged<StoryEvent> onVisit;
  final VoidCallback onLeave;
  final VoidCallback onDress;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final narrow =
          bounds.maxWidth < 600 || bounds.maxHeight > bounds.maxWidth * .85;
      final scene = Image.asset('assets/scenes/home.webp', fit: BoxFit.cover);
      if (narrow) {
        final artHeight = (bounds.maxHeight * .53).clamp(
          bounds.maxWidth * .56,
          bounds.maxWidth * .82,
        );
        return SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(width: bounds.maxWidth, height: artHeight, child: scene),
              Container(
                constraints: BoxConstraints(
                  minHeight: (bounds.maxHeight - artHeight).clamp(
                    0.0,
                    bounds.maxHeight,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(8, 14, 14, 8),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xff294c43), Color(0xff0b2020)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          _portrait(),
                          Text(
                            '${player.name} · ${player.origin.label}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xffefd298)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          for (final event in events) _eventButton(event),
                          _wardrobe(),
                          _door(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          scene,
          for (final event in events)
            Align(
              alignment: event.id == 'home_rest'
                  ? const Alignment(-.74, .05)
                  : const Alignment(.72, .11),
              child: _eventButton(event),
            ),
          Align(alignment: const Alignment(0, -.23), child: _door()),
          Positioned(
            left: 12,
            bottom: 0,
            height: bounds.maxHeight * .39,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (bounds.maxHeight > 300) _portrait(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _wardrobe(),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _portrait() => InkWell(
    onTap: onDress,
    child: PlayerPortrait(player: player),
  );

  Widget _wardrobe() => OutlinedButton.icon(
    style: _buttonStyle(),
    onPressed: onDress,
    icon: const Icon(Icons.checkroom_outlined, size: 20),
    label: const Text('整理衣装'),
  );

  Widget _eventButton(StoryEvent event) => OutlinedButton.icon(
    key: ValueKey('event-${event.id}'),
    style: _buttonStyle(),
    icon: Icon(
      event.id == 'home_rest' ? Icons.bedtime_outlined : Icons.mail_outline,
      size: 20,
    ),
    onPressed: () => onVisit(event),
    label: Text(event.title),
  );

  Widget _door() => OutlinedButton.icon(
    style: _buttonStyle(),
    onPressed: onLeave,
    icon: const Icon(Icons.map_outlined, size: 20),
    label: const Text('出门游历'),
  );

  ButtonStyle _buttonStyle() => OutlinedButton.styleFrom(
    minimumSize: const Size(0, 48),
    backgroundColor: const Color(0xed102d2c),
    foregroundColor: const Color(0xffffebc1),
    side: const BorderSide(color: Color(0xffddb77e)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    textStyle: const TextStyle(
      fontFamily: 'JianghuSans',
      fontSize: 16,
      letterSpacing: 1,
    ),
  );
}
