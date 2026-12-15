import 'dart:math' as math;

import 'package:app_game_player/app_game_player.dart';
import 'package:material_ui/material_ui.dart';

import 'player_portrait.dart';

const _gold = Color(0xffefd298);
const _ivory = Color(0xfff9efdc);
const _line = Color(0x556cb1a4);
const _ink = Color(0xff102d2c);

/// Reuse the same portrait and palette controls at home and during creation.
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.player,
    required this.onSubmit,
    this.savedLocation,
    this.browse = false,
    this.wardrobe = false,
    this.onCancel,
    this.busy = false,
  });

  final PlayerProfile player;
  final String? savedLocation;
  final bool wardrobe;
  final bool browse;
  final bool busy;
  final ValueChanged<PlayerProfile> onSubmit;
  final VoidCallback? onCancel;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late PlayerProfile _player = widget.player;
  late final _name = TextEditingController(text: _player.name);
  String? _error;
  int _seed = 1959;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _apply(PlayerProfile next) => setState(() => _player = next);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/scenes/mountains.webp',
          fit: BoxFit.cover,
          alignment: const Alignment(-.65, 0),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00052221), Color(0x22052221), Color(0xe6052221)],
              stops: [0, .56, 1],
            ),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, bounds) {
              final wide =
                  bounds.maxWidth >= 800 ||
                  (bounds.maxWidth >= 580 && bounds.maxHeight < 510);
              final panelWidth = math.min(
                492.0,
                math.max(336.0, bounds.maxWidth * .52),
              );
              final panel = _panel(wide);
              if (wide) {
                return Row(
                  children: [
                    Expanded(child: _preview(false)),
                    SizedBox(
                      width: panelWidth,
                      child: Center(child: panel),
                    ),
                    SizedBox(width: bounds.maxWidth * .04),
                  ],
                );
              }
              return Column(
                children: [
                  if (bounds.maxHeight > 400)
                    SizedBox(
                      height:
                          widget.savedLocation == null &&
                              !widget.browse &&
                              !widget.wardrobe
                          ? (bounds.maxHeight - 548).clamp(
                              bounds.maxHeight * .26,
                              bounds.maxHeight * .43,
                            )
                          : bounds.maxHeight * .4,
                      child: _preview(true),
                    ),
                  Expanded(
                    child: Align(alignment: Alignment.topCenter, child: panel),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _preview(bool compact) => Stack(
    fit: StackFit.expand,
    children: [
      Padding(
        padding: EdgeInsets.only(top: compact ? 6 : 30),
        child: Align(
          alignment: compact
              ? const Alignment(.75, 1)
              : const Alignment(.18, 1),
          child: PlayerPortrait(player: _player),
        ),
      ),
      if (compact)
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerRight,
              end: Alignment.centerLeft,
              colors: [Color(0x00041b1d), Color(0xf8041b1d)],
              stops: [.29, 1],
            ),
          ),
        ),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [Color(0x00052221), Color(0xff052221)],
            stops: [compact ? .78 : .60, 1],
          ),
        ),
      ),
      Align(
        alignment: compact ? const Alignment(-.78, 0) : const Alignment(0, .83),
        child: FractionallySizedBox(
          widthFactor: compact ? .48 : .72,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Image.asset(
                  'assets/scenes/title.webp',
                  width: 440,
                  semanticLabel: '金庸群侠世界',
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${_player.name}  ·  ${_player.origin.label}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _ivory,
                  letterSpacing: 3,
                  fontSize: compact ? 15 : 19,
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _panel(bool wide) {
    final browse = widget.browse;
    final wardrobe = widget.wardrobe;
    final inset = wide && MediaQuery.sizeOf(context).width >= 800 ? 28.0 : 16.0;
    return Container(
      constraints: const BoxConstraints(maxWidth: 530),
      margin: EdgeInsets.symmetric(vertical: wide ? 20 : 0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xfa173b38), Color(0xfc091f22)],
        ),
        border: Border.all(color: const Color(0xffb99760)),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            blurRadius: 32,
            color: Color(0x60001517),
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          inset,
          wide ? 20 : 10,
          inset,
          wide ? 24 : 12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _heading(),
                    const Divider(height: 24, color: _line),
                    if (browse)
                      _gallery()
                    else ...[
                      if (!wardrobe) _identity(),
                      _appearance(),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (widget.onCancel != null) ...[
                  TextButton(
                    onPressed: widget.busy ? null : widget.onCancel,
                    style: TextButton.styleFrom(foregroundColor: _ivory),
                    child: const Text('返回'),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton(
                    onPressed: widget.busy || _error != null
                        ? null
                        : () => widget.onSubmit(_player),
                    style: FilledButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: _ink,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          browse
                              ? '返回主菜单'
                              : wardrobe
                              ? '确认换装'
                              : '进入江湖',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                            letterSpacing: 4,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(Icons.arrow_forward, size: 20),
                      ],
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

  Widget _heading() => Row(
    children: [
      Text(
        widget.browse
            ? '角色浏览'
            : widget.wardrobe
            ? '整理衣装'
            : '创建角色',
        style: const TextStyle(
          fontSize: 24,
          letterSpacing: 3,
          color: _gold,
          fontWeight: FontWeight.bold,
        ),
      ),
      const Spacer(),
      if (!widget.browse) ...[
        IconButton(
          onPressed: () => _apply(
            widget.player.copyWith(
              name: _player.name,
              gender: _player.gender,
              origin: _player.origin,
            ),
          ),
          tooltip: '还原外观',
          icon: const Icon(Icons.refresh, size: 20, color: _gold),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: _gold,
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          onPressed: () => _apply(randomizePlayerAppearance(_player, _seed++)),
          icon: const Icon(Icons.casino_outlined, size: 19),
          label: const Text('随机外观'),
        ),
      ],
    ],
  );

  Widget _identity() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: _name,
              maxLength: 8,
              autocorrect: false,
              style: const TextStyle(color: _ivory, fontSize: 17),
              decoration: const InputDecoration(
                isDense: true,
                counterText: '',
                labelText: '姓名',
                labelStyle: TextStyle(color: _gold),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: _line),
                ),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() {
                _error = playerNameError(value);
                if (_error == null) {
                  _player = _player.copyWith(name: value);
                }
              }),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 2,
            child: _choices(
              PlayerGender.values,
              _player.gender,
              (v) => v.label,
              (v) => _apply(_player.copyWith(gender: v)),
            ),
          ),
        ],
      ),
      if (_error != null)
        Text(_error!, style: const TextStyle(color: Color(0xffffb4a7))),
      const SizedBox(height: 14),
      _row(
        '出身',
        _choices(
          PlayerOrigin.values,
          _player.origin,
          (v) => v.label,
          (v) => _apply(_player.copyWith(origin: v)),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(left: 54, top: 5, bottom: 12),
        child: Text(
          _player.origin.description,
          style: const TextStyle(fontSize: 13, color: Color(0xffb5c9c1)),
        ),
      ),
    ],
  );

  Widget _appearance() => Column(
    children: [
      _row(
        '发式',
        _choices(
          HairStyle.values,
          _player.hairStyle,
          (v) => v.label,
          (v) => _apply(_player.copyWith(hairStyle: v)),
        ),
      ),
      const SizedBox(height: 8),
      _palette(
        '发色',
        playerHairColors,
        _player.hairColor,
        (v) => _apply(_player.copyWith(hairColor: v)),
      ),
      _palette(
        '肤色',
        playerSkinColors,
        _player.skinColor,
        (v) => _apply(_player.copyWith(skinColor: v)),
      ),
      const Divider(height: 18, color: _line),
      _palette(
        '外袍',
        playerRobeColors,
        _player.robeColor,
        (v) => _apply(_player.copyWith(robeColor: v)),
      ),
      _palette(
        '内衫',
        playerInnerColors,
        _player.innerColor,
        (v) => _apply(_player.copyWith(innerColor: v)),
      ),
      _palette(
        '披巾',
        playerSashColors,
        _player.sashColor,
        (v) => _apply(_player.copyWith(sashColor: v)),
      ),
    ],
  );

  Widget _gallery() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.savedLocation != null) ...[
        OutlinedButton.icon(
          onPressed: () => _apply(widget.player),
          icon: const Icon(Icons.bookmark_outline),
          label: Text('本机角色 · ${widget.player.name} · ${widget.savedLocation}'),
          style: OutlinedButton.styleFrom(foregroundColor: _gold),
        ),
        const SizedBox(height: 14),
      ],
      const Text('主角立绘', style: TextStyle(color: _gold, letterSpacing: 2)),
      const SizedBox(height: 6),
      for (final gender in PlayerGender.values)
        Row(
          spacing: 6,
          children: [
            for (final hair in HairStyle.values)
              Expanded(
                child: _thumbnail(
                  PlayerProfile(gender: gender, hairStyle: hair),
                ),
              ),
          ],
        ),
      const SizedBox(height: 12),
      Text(
        '${_player.name}${_player.honorific}   ·   ${_player.origin.label}   ·   ${_player.hairStyle.label}',
        style: const TextStyle(color: _ivory, fontSize: 16),
      ),
      const SizedBox(height: 6),
      Text(
        '${_player.hairSwatch.label}发  /  ${_player.skinSwatch.label}肤  /  ${_player.robeSwatch.label}外袍  /  ${_player.innerSwatch.label}内衫  /  ${_player.sashSwatch.label}披巾',
        style: const TextStyle(color: _gold, height: 1.6),
      ),
    ],
  );

  Widget _thumbnail(PlayerProfile sample) {
    final selected =
        sample.hairStyle == _player.hairStyle &&
        sample.gender == _player.gender;
    return Tooltip(
      message: '${sample.honorific} · ${sample.hairStyle.label}',
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: selected ? _gold : _line),
          padding: const EdgeInsets.only(top: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        onPressed: () => _apply(sample),
        child: PlayerPortrait(player: sample),
      ),
    );
  }

  Widget _row(String label, Widget control) => Row(
    children: [
      SizedBox(
        width: 54,
        child: Text(
          label,
          style: const TextStyle(color: _gold, letterSpacing: 2, fontSize: 15),
        ),
      ),
      Expanded(child: control),
    ],
  );

  Widget _choices<T>(
    List<T> options,
    T selected,
    String Function(T) label,
    ValueChanged<T> change,
  ) => Row(
    spacing: 6,
    children: [
      for (final item in options)
        Expanded(
          child: Semantics(
            selected: item == selected,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: item == selected ? _gold : _ivory,
                backgroundColor: item == selected
                    ? const Color(0xff375247)
                    : const Color(0x33102021),
                side: BorderSide(color: item == selected ? _gold : _line),
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              onPressed: () => change(item),
              child: Text(label(item)),
            ),
          ),
        ),
    ],
  );

  Widget _palette(
    String title,
    List<PlayerSwatch> palette,
    String selected,
    ValueChanged<String> onSelect,
  ) => _row(
    title,
    Row(
      children: [
        for (final swatch in palette)
          Expanded(
            child: Semantics(
              selected: selected == swatch.id,
              button: true,
              child: Tooltip(
                message: '$title · ${swatch.label}',
                child: InkWell(
                  onTap: () => onSelect(swatch.id),
                  child: SizedBox(
                    height: 43,
                    child: Center(
                      child: Container(
                        width: 32,
                        height: 32,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected == swatch.id
                                ? _gold
                                : const Color(0x44f4e8cf),
                            width: selected == swatch.id ? 2 : 1,
                          ),
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xff000000 | swatch.rgb),
                          ),
                          child: selected != swatch.id
                              ? null
                              : Icon(
                                  Icons.check,
                                  size: 16,
                                  color:
                                      Color(0xff000000 | swatch.rgb)
                                              .computeLuminance() >
                                          .39
                                      ? _ink
                                      : _ivory,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (palette.length < 8) Spacer(flex: 8 - palette.length),
      ],
    ),
  );
}
