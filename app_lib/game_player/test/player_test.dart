import 'package:app_game_player/app_game_player.dart';
import 'package:test/test.dart';

void main() {
  test(
    'complete player appearance round trips without sharing mutable JSON',
    () {
      final original = PlayerProfile(
        name: '阿青7',
        gender: PlayerGender.female,
        origin: PlayerOrigin.healer,
        hairStyle: HairStyle.braided,
        hairColor: 'silver',
        skinColor: 'deep',
        robeColor: 'purple',
        sashColor: 'gold',
        innerColor: 'red',
      );
      final json = original.toJson();
      final restored = PlayerProfile.fromJson(json);
      expect(restored.toJson(), original.toJson());
      json['name'] = 'changed';
      expect(restored.name, '阿青7');
      expect(original.copyWith(robeColor: 'white').robeColor, 'white');
      expect(original.robeColor, 'purple');
    },
  );

  test('creation rejects unsupported names and invalid palette selections', () {
    for (final name in [
      '',
      '九个字的名字太长了',
      ' 阿青',
      '阿 青',
      '阿青!',
      '阿青\n',
      '\u9ff0',
      '𠀀',
      '🙂',
    ]) {
      expect(playerNameError(name), isNotNull, reason: name);
      expect(() => PlayerProfile(name: name), throwsFormatException);
    }
    for (final name in ['查内姆', 'ABCDEFG8', '阿青123']) {
      expect(playerNameError(name), isNull);
    }
    expect(() => PlayerProfile(hairColor: 'missing'), throwsFormatException);
    expect(
      () => PlayerProfile().copyWith(skinColor: 'missing'),
      throwsFormatException,
    );
  });

  test('explicit malformed profile values never silently receive defaults', () {
    final original = PlayerProfile().toJson();
    for (final entry in <String, Object?>{
      'version': 2,
      'characterId': 'character.duan_yu',
      'name': 12,
      'gender': 'unknown',
      'origin': null,
      'hairStyle': 'unknown',
      'hairColor': 'missing',
      'skinColor': 2,
      'robeColor': 'missing',
      'sashColor': 'missing',
      'innerColor': 'missing',
    }.entries) {
      expect(
        () => PlayerProfile.fromJson({...original, entry.key: entry.value}),
        throwsFormatException,
        reason: entry.key,
      );
    }
    for (final key in original.keys) {
      expect(
        () => PlayerProfile.fromJson({...original}..remove(key)),
        throwsFormatException,
        reason: key,
      );
    }
  });

  test('cosmetic seeds are reproducible and keep identity choices', () {
    final player = PlayerProfile(
      name: '阿青',
      gender: PlayerGender.female,
      origin: PlayerOrigin.healer,
    );
    final a = randomizePlayerAppearance(player, 12345);
    expect(a.toJson(), randomizePlayerAppearance(player, 12345).toJson());
    expect(a.name, player.name);
    expect(a.gender, player.gender);
    expect(a.origin, player.origin);
    expect(player.hairColor, 'ink');
    expect(
      a.toJson(),
      isNot(randomizePlayerAppearance(player, 54321).toJson()),
    );
    expect(() => randomizePlayerAppearance(player, 0), throwsRangeError);
    expect(
      () => randomizePlayerAppearance(player, 2147483647),
      throwsRangeError,
    );
  });

  test('dialogue resolves the chosen name and gender terms', () {
    const line = '{charname}{honorific}，这位{peer}在等你。';
    expect(renderPlayerText(line, PlayerProfile()), '查内姆少侠，这位兄弟在等你。');
    expect(
      renderPlayerText(
        line,
        PlayerProfile(name: '阿青', gender: PlayerGender.female),
      ),
      '阿青女侠，这位姑娘在等你。',
    );
  });
}
