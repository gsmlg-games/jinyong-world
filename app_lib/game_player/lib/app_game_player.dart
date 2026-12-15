/// Pure protagonist creation data. Static identity remains character.player in
/// app_game_characters; this package owns each player's selected configuration.
library;

enum PlayerGender {
  male('男'),
  female('女');

  const PlayerGender(this.label);
  final String label;
}

enum PlayerOrigin {
  swordsman('剑客', '负剑远游，心向江湖。'),
  healer('医者', '悬壶济世，行走四方。'),
  wanderer('散修', '独来独往，自寻前路。');

  const PlayerOrigin(this.label, this.description);
  final String label;
  final String description;
}

enum HairStyle {
  tied('高束'),
  loose('披发'),
  braided('编辫'),
  short('短发');

  const HairStyle(this.label);
  final String label;
}

final class PlayerSwatch {
  const PlayerSwatch(this.id, this.label, this.rgb);
  final String id;
  final String label;

  /// An RGB value with no platform-specific Color dependency.
  final int rgb;
}

const playerHairColors = <PlayerSwatch>[
  PlayerSwatch('ink', '墨青', 0x202634),
  PlayerSwatch('black', '玄黑', 0x16171b),
  PlayerSwatch('brown', '栗棕', 0x684536),
  PlayerSwatch('silver', '霜白', 0xcbd0d5),
  PlayerSwatch('gold', '浅金', 0xc19b53),
  PlayerSwatch('red', '赭红', 0x8e3f3a),
  PlayerSwatch('purple', '暗紫', 0x634771),
  PlayerSwatch('blue', '靛蓝', 0x385b8b),
];
const playerSkinColors = <PlayerSwatch>[
  PlayerSwatch('warm', '暖玉', 0xe9bd9c),
  PlayerSwatch('fair', '凝脂', 0xf3d9be),
  PlayerSwatch('tan', '麦色', 0xc38c65),
  PlayerSwatch('deep', '古铜', 0x8b5943),
];
const playerRobeColors = <PlayerSwatch>[
  PlayerSwatch('jade', '青碧', 0x3b857e),
  PlayerSwatch('blue', '湖蓝', 0x3a6596),
  PlayerSwatch('red', '朱砂', 0xa94d4b),
  PlayerSwatch('purple', '烟紫', 0x766087),
  PlayerSwatch('gold', '秋黄', 0xb48d47),
  PlayerSwatch('white', '月白', 0xd4d8ce),
  PlayerSwatch('black', '玄墨', 0x353c46),
  PlayerSwatch('green', '竹绿', 0x63805a),
];
const playerSashColors = <PlayerSwatch>[
  PlayerSwatch('crimson', '绛红', 0xa53845),
  PlayerSwatch('gold', '金黄', 0xc9a559),
  PlayerSwatch('blue', '苍蓝', 0x3c6489),
  PlayerSwatch('white', '素白', 0xdcdace),
  PlayerSwatch('black', '乌黑', 0x252a33),
  PlayerSwatch('purple', '紫藤', 0x806391),
  PlayerSwatch('green', '松绿', 0x426d53),
  PlayerSwatch('brown', '赭石', 0x8c6249),
];
const playerInnerColors = <PlayerSwatch>[
  PlayerSwatch('blue', '湛蓝', 0x346ac4),
  PlayerSwatch('white', '米白', 0xe4decd),
  PlayerSwatch('black', '墨灰', 0x343b48),
  PlayerSwatch('red', '胭红', 0xb44d61),
  PlayerSwatch('gold', '淡金', 0xcfb66e),
  PlayerSwatch('purple', '丁香', 0x9980b2),
  PlayerSwatch('green', '碧绿', 0x5e9c81),
  PlayerSwatch('brown', '茶褐', 0x94735b),
];

String? playerNameError(String value) {
  final match = RegExp(r'^[\u4e00-\u9fefA-Za-z0-9]{1,8}$').firstMatch(value);
  if (match == null || match.end != value.length) {
    return '姓名须为一至八个汉字、英文字母或数字。';
  }
  return null;
}

PlayerSwatch _swatch(List<PlayerSwatch> palette, String id, String field) {
  for (final swatch in palette) {
    if (swatch.id == id) return swatch;
  }
  throw FormatException('主角的$field无效');
}

final class PlayerProfile {
  factory PlayerProfile({
    String name = '查内姆',
    PlayerGender gender = PlayerGender.male,
    PlayerOrigin origin = PlayerOrigin.swordsman,
    HairStyle hairStyle = HairStyle.tied,
    String hairColor = 'ink',
    String skinColor = 'warm',
    String robeColor = 'jade',
    String sashColor = 'crimson',
    String innerColor = 'blue',
  }) {
    final error = playerNameError(name);
    if (error != null) throw FormatException(error);
    _swatch(playerHairColors, hairColor, '发色');
    _swatch(playerSkinColors, skinColor, '肤色');
    _swatch(playerRobeColors, robeColor, '外袍颜色');
    _swatch(playerSashColors, sashColor, '披巾颜色');
    _swatch(playerInnerColors, innerColor, '内衫颜色');
    return PlayerProfile._(
      name,
      gender,
      origin,
      hairStyle,
      hairColor,
      skinColor,
      robeColor,
      sashColor,
      innerColor,
    );
  }

  const PlayerProfile._(
    this.name,
    this.gender,
    this.origin,
    this.hairStyle,
    this.hairColor,
    this.skinColor,
    this.robeColor,
    this.sashColor,
    this.innerColor,
  );

  factory PlayerProfile.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1 || json['characterId'] != 'character.player') {
      throw const FormatException('主角资料版本或身份不兼容');
    }
    String readString(String key) {
      final value = json[key];
      if (value is! String) throw FormatException('主角的$key无效');
      return value;
    }

    T readEnum<T extends Enum>(String key, List<T> values) {
      final name = readString(key);
      for (final value in values) {
        if (value.name == name) return value;
      }
      throw FormatException('主角的$key无效');
    }

    return PlayerProfile(
      name: readString('name'),
      gender: readEnum('gender', PlayerGender.values),
      origin: readEnum('origin', PlayerOrigin.values),
      hairStyle: readEnum('hairStyle', HairStyle.values),
      hairColor: readString('hairColor'),
      skinColor: readString('skinColor'),
      robeColor: readString('robeColor'),
      sashColor: readString('sashColor'),
      innerColor: readString('innerColor'),
    );
  }

  final String name;
  final PlayerGender gender;
  final PlayerOrigin origin;
  final HairStyle hairStyle;
  final String hairColor;
  final String skinColor;
  final String robeColor;
  final String sashColor;
  final String innerColor;
  String get characterId => 'character.player';
  String get honorific => gender == PlayerGender.male ? '少侠' : '女侠';
  PlayerSwatch get hairSwatch => _swatch(playerHairColors, hairColor, '发色');
  PlayerSwatch get skinSwatch => _swatch(playerSkinColors, skinColor, '肤色');
  PlayerSwatch get robeSwatch => _swatch(playerRobeColors, robeColor, '外袍颜色');
  PlayerSwatch get sashSwatch => _swatch(playerSashColors, sashColor, '披巾颜色');
  PlayerSwatch get innerSwatch =>
      _swatch(playerInnerColors, innerColor, '内衫颜色');

  PlayerProfile copyWith({
    String? name,
    PlayerGender? gender,
    PlayerOrigin? origin,
    HairStyle? hairStyle,
    String? hairColor,
    String? skinColor,
    String? robeColor,
    String? sashColor,
    String? innerColor,
  }) => PlayerProfile(
    name: name ?? this.name,
    gender: gender ?? this.gender,
    origin: origin ?? this.origin,
    hairStyle: hairStyle ?? this.hairStyle,
    hairColor: hairColor ?? this.hairColor,
    skinColor: skinColor ?? this.skinColor,
    robeColor: robeColor ?? this.robeColor,
    sashColor: sashColor ?? this.sashColor,
    innerColor: innerColor ?? this.innerColor,
  );

  Map<String, dynamic> toJson() => {
    'version': 1,
    'characterId': characterId,
    'name': name,
    'gender': gender.name,
    'origin': origin.name,
    'hairStyle': hairStyle.name,
    'hairColor': hairColor,
    'skinColor': skinColor,
    'robeColor': robeColor,
    'sashColor': sashColor,
    'innerColor': innerColor,
  };
}

/// Cosmetic variation uses a separate explicit seed, leaving battle RNG intact.
/// Park-Miller products remain below 2^53 for identical VM and Web arithmetic.
PlayerProfile randomizePlayerAppearance(PlayerProfile player, int seed) {
  if (seed < 1 || seed >= 2147483647) {
    throw RangeError.range(seed, 1, 2147483646, 'seed');
  }
  var state = seed;
  int next(int count) {
    state = (state * 16807) % 2147483647;
    return state % count;
  }

  return player.copyWith(
    hairStyle: HairStyle.values[next(HairStyle.values.length)],
    hairColor: playerHairColors[next(playerHairColors.length)].id,
    skinColor: playerSkinColors[next(playerSkinColors.length)].id,
    robeColor: playerRobeColors[next(playerRobeColors.length)].id,
    sashColor: playerSashColors[next(playerSashColors.length)].id,
    innerColor: playerInnerColors[next(playerInnerColors.length)].id,
  );
}

String renderPlayerText(String text, PlayerProfile player) => text
    .replaceAll('{charname}', player.name)
    .replaceAll('{honorific}', player.honorific)
    .replaceAll('{peer}', player.gender == PlayerGender.male ? '兄弟' : '姑娘');
