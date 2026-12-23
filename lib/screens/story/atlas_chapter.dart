part of 'story_atlas.dart';

extension _Chapter on _StoryAtlasState {
  Widget _chapter(StoryLine line, bool narrow, bool short) {
    final route = line.chosenRoute(widget.state);
    final done = line.completed(widget.state);
    final target = _intro ?? line.nextEvent(widget.state);
    final mustRest =
        widget.state.hp == 0 &&
        target != null &&
        target.choices.every(
          (c) => !choiceAvailable(c, widget.state) || c.encounterId != null,
        );
    final next = mustRest ? widget.content.eventById('village_rest') : target;
    final partner = _campaign.partnerOf(line);
    final bonds = _campaign.bondsWith(line.keeperId, widget.state);
    final compact = narrow || short;
    final diagram = _branchGraph(line, route, done, compact);
    final info = _inspector(line, route, done, next, partner, bonds, compact);
    if (short) {
      return Row(
        children: [
          Expanded(child: diagram),
          Expanded(child: info),
        ],
      );
    }
    return Column(
      children: [
        Expanded(flex: narrow ? 5 : 6, child: diagram),
        Expanded(flex: narrow ? 5 : 4, child: info),
      ],
    );
  }

  Widget _branchGraph(
    StoryLine line,
    StoryEvent? route,
    bool done,
    bool compact,
  ) {
    final size = compact ? const Size(376, 330) : const Size(1050, 334);
    final origin = compact
        ? const Rect.fromLTWH(96, 9, 184, 57)
        : const Rect.fromLTWH(28, 104, 234, 86);
    final prize = compact
        ? const Rect.fromLTWH(96, 214, 184, 57)
        : const Rect.fromLTWH(788, 104, 234, 86);
    final wires = <Wire>[];
    final children = <Widget>[];
    void node(
      Rect rect,
      int index,
      String title,
      String subtitle,
      IconData icon, {
      bool passed = false,
      bool closed = false,
      bool active = false,
    }) {
      final selected = _selected == index;
      final tone = selected || passed
          ? atlasGold
          : active
          ? atlasTeal
          : atlasMuted;
      children.add(
        Positioned.fromRect(
          rect: rect,
          child: _Tile(
            key: ValueKey('story-node-$index'),
            accent: tone,
            emphasis: selected || active,
            label: '$title · $subtitle',
            onTap: () => _inspect(index),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 16),
              child: Row(
                children: [
                  Icon(
                    passed ? Icons.check_circle_outline : icon,
                    size: compact ? 20 : 26,
                    color: tone,
                  ),
                  SizedBox(width: compact ? 7 : 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            title,
                            style: TextStyle(
                              color: closed ? atlasMuted : atlasPaper,
                              fontSize: compact ? 15 : 19,
                              fontWeight: FontWeight.w600,
                              letterSpacing: .8,
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 2 : 5),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            subtitle,
                            style: TextStyle(
                              color: tone,
                              fontSize: compact ? 12 : 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    node(
      origin,
      0,
      line.opening.title,
      '寻迹 · ${_place(line.opening)}',
      Icons.explore_outlined,
      passed: route != null,
      active: route == null && _intro == null,
    );
    node(
      prize,
      3,
      line.title,
      done ? '天书入卷' : '完成任一分支',
      Icons.auto_stories_outlined,
      passed: done,
    );
    for (final (index, branch) in line.routes.indexed) {
      final box = compact
          ? Rect.fromLTWH(5 + index * 190, 103, 176, 71)
          : Rect.fromLTWH(388, 28 + index * 148, 274, 90);
      final closed = route != null && route != branch;
      final selected = route == branch;
      final duel = branch.choices.first.encounterId != null;
      final waived = selected && line.usedBond(widget.state);
      final action = line.opening.choices[index];
      final color = closed
          ? const Color(0xff375354)
          : selected
          ? atlasGold
          : _slate;
      wires.add(
        wire(
          compact ? origin.bottomCenter : origin.centerRight,
          compact ? box.topCenter : box.centerLeft,
          color: color,
          vertical: compact,
        ),
      );
      wires.add(
        wire(
          compact ? box.bottomCenter : box.centerRight,
          compact ? prize.topCenter : prize.centerLeft,
          vertical: compact,
          color: done && selected
              ? atlasGold
              : closed
              ? const Color(0xff375354)
              : _slate,
        ),
      );
      node(
        box,
        index + 1,
        action.text,
        '${closed
            ? '已分流'
            : waived
            ? '旧识免战'
            : duel
            ? (done && selected ? '切磋获胜' : '切磋')
            : '探访'} · ${_place(branch)}',
        closed
            ? Icons.block
            : waived
            ? Icons.handshake_outlined
            : duel
            ? Icons.sports_martial_arts
            : Icons.chat_bubble_outline,
        closed: closed,
        active: selected && !done,
        passed: selected && done,
      );
    }
    return GraphCanvas(extent: size, wires: wires, children: children);
  }

  Widget _inspector(
    StoryLine line,
    StoryEvent? route,
    bool done,
    StoryEvent? next,
    StoryLine partner,
    int bonds,
    bool compact,
  ) {
    final branch = _selected == 1 || _selected == 2
        ? line.routes[_selected - 1]
        : null;
    final selected = branch ?? (_selected == 0 ? line.opening : null);
    final closed = branch != null && route != null && route != branch;
    final String title;
    final String message;
    if (selected == null) {
      title = done ? '《${line.title}》已入卷' : '天书 · ${line.title}';
      message = done
          ? route!.choices.first.effects.message
          : '在${_place(line.opening)}找到${line.keeperName}，从两条线索中选择一条，完成后可得《${line.title}》。';
    } else if (branch == null) {
      title = '${_place(selected)} · ${selected.title}';
      message = selected.text;
    } else if (closed) {
      title = '${branch.title} · 已分流';
      message =
          '你已选择「${line.opening.choices[line.routes.indexOf(route)].text}」。两条线索通向同一本天书，本次旅程仅可完成其中一条。';
    } else {
      title = '${_place(branch)} · ${branch.title}';
      message = route == null
          ? line.opening.choices[_selected - 1].effects.message
          : branch.text;
    }
    final chosen = route == null
        ? null
        : line.opening.choices[line.routes.indexOf(route)].text;
    final knows = partner.completed(widget.state);
    final battle = branch?.choices.first.encounterId != null;
    final hint = battle && !closed && !done
        ? (knows ? '已获《${partner.title}》，可免切磋' : '先获《${partner.title}》可免切磋')
        : '同守《${partner.title}》';
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xf40a2326),
        border: Border(top: BorderSide(color: Color(0x806f9a8e))),
      ),
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 15 : 32,
        vertical: compact ? 8 : 14,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey((line.id, _selected)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_intro != null) ...[
                      const Text(
                        '序章未完 · 前往山间古祠查明残卷的来历后，便可自由寻访十四天书。',
                        style: TextStyle(color: atlasTeal, height: 1.6),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: atlasGold,
                            fontSize: compact ? 16 : 19,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '守卷人 · ${line.keeperName}    结缘 $bonds / 2',
                          style: const TextStyle(
                            color: atlasTeal,
                            fontSize: 13,
                          ),
                        ),
                        TextButton.icon(
                          key: const ValueKey('related-story'),
                          onPressed: () => _select(partner),
                          icon: const Icon(Icons.link, size: 17),
                          label: Text(hint),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: atlasTeal,
                            textStyle: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                    if (chosen != null && route != null && !closed) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _place(line.opening),
                            style: const TextStyle(color: atlasMuted),
                          ),
                          const Icon(Icons.east, size: 15, color: atlasMuted),
                          Text(
                            chosen,
                            style: const TextStyle(color: atlasGold),
                          ),
                          const Icon(Icons.east, size: 15, color: atlasMuted),
                          Text(
                            '${_place(route)} · ${route.title}',
                            style: const TextStyle(color: atlasMuted),
                          ),
                          if (done) ...[
                            const Icon(Icons.east, size: 15, color: atlasMuted),
                            Text(
                              line.usedBond(widget.state)
                                  ? '凭旧识免战'
                                  : route.choices.first.encounterId != null
                                  ? '切磋获胜'
                                  : route.choices.first.text,
                              style: const TextStyle(color: atlasGold),
                            ),
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      renderPlayerText(message, widget.state.player),
                      style: TextStyle(
                        color: atlasPaper,
                        height: 1.7,
                        fontSize: compact ? 14 : 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                TextButton(onPressed: _back, child: const Text('总览')),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: next != null
                        ? FilledButton.icon(
                            key: const ValueKey('follow-story'),
                            style: FilledButton.styleFrom(
                              backgroundColor: atlasGold,
                              foregroundColor: atlasInk,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                            ),
                            onPressed: () => _follow(next),
                            icon: const Icon(Icons.near_me_outlined, size: 18),
                            label: FittedBox(
                              child: Text(
                                next.id == 'village_rest'
                                    ? '气血耗尽 · 回村休整'
                                    : _intro != null
                                    ? '先过序章 · ${_place(next)}'
                                    : '前往${_place(next)} · ${next.title}',
                              ),
                            ),
                          )
                        : OutlinedButton(
                            onPressed: () => _select(partner),
                            child: FittedBox(
                              child: Text('查看《${partner.title}》'),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
