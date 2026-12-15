import 'dart:math' as math;

import 'package:app_game_player/app_game_player.dart';
import 'package:material_ui/material_ui.dart';

import '../player/player_portrait.dart';

class MainMenu extends StatelessWidget {
  const MainMenu({
    super.key,
    required this.player,
    required this.onNew,
    required this.onContinue,
    required this.onBrowse,
    required this.onExit,
    this.error,
  });

  final PlayerProfile? player;
  final VoidCallback onNew;
  final VoidCallback? onContinue;
  final VoidCallback onBrowse;
  final VoidCallback onExit;
  final String? error;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, bounds) {
        final portrait = bounds.maxWidth < bounds.maxHeight * .95;
        final width = math.min(540.0, bounds.maxWidth * (portrait ? .86 : .47));
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/scenes/mountains.webp',
              fit: BoxFit.cover,
              alignment: const Alignment(-.6, 0),
            ),
            Align(
              alignment: portrait
                  ? Alignment.topCenter
                  : const Alignment(.8, 1),
              child: SizedBox(
                width: bounds.maxWidth * (portrait ? .9 : .54),
                height: bounds.maxHeight * (portrait ? .61 : .97),
                child: Align(
                  alignment: portrait
                      ? Alignment.topCenter
                      : Alignment.bottomCenter,
                  child: PlayerPortrait(player: player ?? PlayerProfile()),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: portrait ? Alignment.topCenter : Alignment.centerRight,
                  end: portrait ? Alignment.bottomCenter : Alignment.centerLeft,
                  colors: const [
                    Color(0x00031b1c),
                    Color(0x29031b1c),
                    Color(0xe1072626),
                    Color(0xfa061c1e),
                  ],
                  stops: portrait
                      ? const [0, .25, .44, .52]
                      : const [0, .38, .72, 1],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00061c1e), Color(0xff061c1e)],
                  stops: [.78, 1],
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: portrait
                    ? const Alignment(0, .79)
                    : const Alignment(-.74, 0),
                child: SizedBox(
                  width: width,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/scenes/title.webp',
                          width: width,
                          semanticLabel: '金庸群侠世界',
                        ),
                        SizedBox(height: portrait ? 14 : 32),
                        SizedBox(
                          width: math.min(278, width * .84),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 12,
                            children: [
                              _item('新游戏', onNew, primary: player == null),
                              _item(
                                '继续游戏',
                                onContinue,
                                primary: player != null,
                              ),
                              _item('角色浏览', onBrowse),
                              _item('退出', onExit),
                            ],
                          ),
                        ),
                        if (error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Color(0xffffc5a8)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _item(String text, VoidCallback? onPressed, {bool primary = false}) =>
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 54),
          backgroundColor: primary
              ? const Color(0xfff1d29a)
              : const Color(0xa60a2526),
          foregroundColor: primary
              ? const Color(0xff102b29)
              : const Color(0xffffe5b4),
          disabledForegroundColor: const Color(0xff94a29c),
          side: BorderSide(
            color: onPressed == null
                ? const Color(0x668da499)
                : const Color(0xffd8b881),
          ),
          shape: const BeveledRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(9)),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          text,
          style: const TextStyle(
            letterSpacing: 6,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}
