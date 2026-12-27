part of 'opening_scene.dart';

class _BookMission extends StatelessWidget {
  const _BookMission(this.time, this.campaign);

  final double time;
  final Campaign campaign;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final books = campaign.stories;
      final rows = bounds.maxWidth < bounds.maxHeight ? 2 : 1;
      final columns = books.length ~/ rows;
      final small = bounds.maxHeight < 500;
      final gap = SizedBox(height: small ? 10 : 24);
      final font = (bounds.maxHeight * .031).clamp(16.0, 25.0);
      final opacity = _fade(time, 13.5, 14.2) * (1 - _fade(time, 18.9, 19.6));
      return Padding(
        padding: EdgeInsets.fromLTRB(14, small ? 52 : 60, 14, small ? 12 : 36),
        child: Opacity(
          opacity: opacity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '主线任务  ·  十四天书',
                  style: TextStyle(
                    color: _gold,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 4,
                    fontSize: font * 1.48,
                  ),
                ),
              ),
              gap,
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    spacing: 18,
                    children: [
                      for (
                        var first = 0;
                        first < books.length;
                        first += columns
                      )
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = first; i < first + columns; i++)
                              _Volume(books[i].title, i, time),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              gap,
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '完成十四本天书的故事，找到回家的路。\n第一条线索，就在竹溪小筑的书案上。',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _paper,
                    fontSize: font,
                    letterSpacing: 1.3,
                    height: 1.65,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Volume extends StatelessWidget {
  const _Volume(this.title, this.index, this.time);

  final String title;
  final int index;
  final double time;

  @override
  Widget build(BuildContext context) {
    final start = 13.75 + index * .105;
    final shown = _fade(time, start, start + .56);
    return Transform.translate(
      offset: Offset(0, -55 * (1 - shown)),
      child: Opacity(
        opacity: shown,
        child: SizedBox(
          width: 78,
          height: 260,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // The three scrolls are centred at 20%, 50% and 80% of the sheet.
              Image.asset(
                'assets/scenes/book_scrolls.webp',
                fit: BoxFit.cover,
                alignment: Alignment((index % 3 - 1) * .86, 0),
                excludeFromSemantics: true,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 81),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title.split('').join('\n'),
                    semanticsLabel: title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 26,
                      height: 1.18,
                      color: _ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
