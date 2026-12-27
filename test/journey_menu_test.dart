import 'package:app_game_core/app_game_core.dart';
import 'package:app_game_storage/app_game_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinyong_world/bootstrap.dart';
import 'package:jinyong_world/screens/game/journey_screen.dart';
import 'package:jinyong_world/screens/player/player_portrait.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late WorldContent content;
  late String original;

  setUpAll(() async {
    content = await loadBundledContent();
    original = encodeGameSave(
      GameState.initial(
        content,
        player: PlayerProfile(name: '林澈'),
      ).copyWith(locationId: 'village', turn: 7),
      BattleTactic.defensive,
    );
  });

  String? slot;
  var rejectWrites = false;
  var writes = 0;

  Future<void> launch(
    WidgetTester tester, {
    Size size = const Size(1100, 760),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: JourneyScreen(
          content: content,
          readSave: () async => slot,
          writeSave: (value) async {
            writes++;
            if (rejectWrites) throw StateError('Storage unavailable');
            slot = value;
          },
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  setUp(() {
    slot = original;
    rejectWrites = false;
    writes = 0;
  });

  testWidgets('empty menu, read-only gallery, exit and return', (tester) async {
    slot = null;
    await launch(tester, size: const Size(320, 640));
    expect(find.text('新游戏'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, '继续游戏'))
          .enabled,
      isFalse,
    );
    await tap(tester, find.text('角色浏览'));
    expect(find.byType(PlayerPortrait), findsNWidgets(9));
    await tap(tester, find.byTooltip('女侠 · 短发'));
    expect(find.textContaining('查内姆女侠'), findsOneWidget);
    await tap(tester, find.text('返回主菜单'));
    await tap(tester, find.text('退出'));
    expect(find.text('已退出游戏'), findsOneWidget);
    await tap(tester, find.text('返回主菜单'));
    expect(find.text('新游戏'), findsOneWidget);
    expect(writes, 0);
  });

  testWidgets('saved appearance can be previewed without modifying the slot', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, find.text('角色浏览'));
    expect(find.textContaining('林澈少侠'), findsOneWidget);
    await tap(tester, find.byTooltip('女侠 · 编辫'));
    expect(find.textContaining('查内姆女侠'), findsOneWidget);
    await tap(tester, find.text('本机角色 · 林澈 · 溪山村'));
    expect(find.textContaining('林澈少侠'), findsOneWidget);
    await tap(tester, find.text('返回主菜单'));
    await tap(tester, find.text('继续游戏'));
    expect(find.text('林澈 · 溪山村'), findsOneWidget);
    expect(find.text('江湖行动 7'), findsOneWidget);
    expect(writes, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('invalid names and cancelled overwrites never replace a save', (
    tester,
  ) async {
    await launch(tester, size: const Size(740, 375));
    await tap(tester, find.text('新游戏'));
    await tester.enterText(find.byType(TextField), '!bad');
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, '进入江湖'))
          .enabled,
      isFalse,
    );
    await tester.enterText(find.byType(TextField), '柳云');
    await tester.pump();
    await tap(tester, find.text('随机外观'));
    final preview = tester
        .widget<PlayerPortrait>(find.byType(PlayerPortrait))
        .player;
    expect(preview.name, '柳云');
    expect(preview.toJson(), isNot(PlayerProfile(name: '柳云').toJson()));
    await tap(tester, find.byTooltip('还原外观'));
    expect(
      tester
          .widget<PlayerPortrait>(find.byType(PlayerPortrait))
          .player
          .toJson(),
      PlayerProfile(name: '柳云').toJson(),
    );
    await tap(tester, find.text('进入江湖'));
    await tap(tester, find.text('取消'));
    expect(slot, original);
    expect(writes, 0);
    await tap(tester, find.text('进入江湖'));
    await tap(tester, find.text('确认覆盖'));
    expect(writes, 1);
    expect(decodeGameSave(slot!, content).state.player.name, '柳云');
    expect(find.text('出门游历'), findsNothing);
    await tap(tester, find.text('跳过开场'));
    expect(find.text('柳云 · 竹溪小筑'), findsOneWidget);
    expect(find.textContaining('天书收集系统已绑定'), findsOneWidget);
    expect(find.textContaining('完成十四本天书的故事'), findsOneWidget);
    expect(writes, 1);
    await tap(tester, find.byKey(const ValueKey('open-atlas')));
    expect(find.text('已获 0 / 14'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('follow-prologue')));
    expect(find.text('村口传闻'), findsOneWidget);
    expect(find.textContaining('一条孤零零的帆船'), findsOneWidget);
    expect(writes, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a new hero crosses into the books and binds once', (
    tester,
  ) async {
    slot = null;
    await launch(tester);
    await tap(tester, find.text('新游戏'));
    await tester.enterText(find.byType(TextField), '沈听雨');
    await tap(tester, find.text('女'));
    await tap(tester, find.text('编辫'));
    await tap(tester, find.text('进入江湖'));
    final saved = slot!;
    final hero = decodeGameSave(saved, content).state.player;
    expect(hero.gender, PlayerGender.female);
    expect(hero.hairStyle, HairStyle.braided);
    expect(find.textContaining('桨声'), findsOneWidget);
    await tap(tester, find.byTooltip('暂停开场'));
    await tester.pump(const Duration(seconds: 25));
    expect(find.textContaining('桨声'), findsOneWidget);
    await tap(tester, find.byTooltip('继续播放'));
    await tester.pump(const Duration(seconds: 6));
    expect(find.textContaining('穿越'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('天书收集系统'), findsOneWidget);
    expect(find.textContaining('沈听雨女侠'), findsOneWidget);
    expect(find.textContaining('绑定成功'), findsOneWidget);
    expect(
      tester
          .widget<PlayerPortrait>(find.byType(PlayerPortrait))
          .player
          .toJson(),
      hero.toJson(),
    );
    await tester.pump(const Duration(seconds: 5));
    expect(find.textContaining('主线任务'), findsOneWidget);
    expect(find.textContaining('完成十四本天书的故事'), findsOneWidget);
    for (final book in content.campaign!.stories) {
      expect(find.bySemanticsLabel(book.title), findsOneWidget);
    }
    expect(find.textContaining('天书残卷'), findsNothing);
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('沈听雨 · 竹溪小筑'), findsOneWidget);
    expect(find.text('天书脉络  0 / 14'), findsOneWidget);
    expect(find.text('江湖行动 0'), findsOneWidget);
    expect(slot, saved);
    expect(writes, 1);
    await tap(tester, find.byTooltip('保存并退出'));
    expect(slot, saved);
    await tap(tester, find.text('继续游戏'));
    expect(find.text('跳过开场'), findsNothing);
    expect(find.text('沈听雨 · 竹溪小筑'), findsOneWidget);
    expect(writes, 2);
    await tap(tester, find.text('书案密函'));
    expect(find.textContaining('沈听雨女侠亲启'), findsOneWidget);
    expect(find.textContaining('系统已苏醒'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('quitting during the opening leaves a playable initial save', (
    tester,
  ) async {
    slot = null;
    await launch(tester);
    await tap(tester, find.text('新游戏'));
    await tap(tester, find.text('进入江湖'));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('跳过开场'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());

    await launch(tester);
    await tap(tester, find.text('继续游戏'));
    expect(find.text('跳过开场'), findsNothing);
    expect(find.text('书案密函'), findsOneWidget);
    expect(find.text('江湖行动 0'), findsOneWidget);
    expect(writes, 1);
    expect(
      decodeGameSave(slot!, content).state.toJson(),
      GameState.initial(content).toJson(),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reduced motion keeps each scene readable until advanced', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    slot = null;
    await launch(tester, size: const Size(320, 640));
    await tap(tester, find.text('新游戏'));
    await tap(tester, find.text('进入江湖'));
    await tester.pump(const Duration(seconds: 30));
    expect(find.textContaining('桨声'), findsOneWidget);
    await tap(tester, find.text('下一幕'));
    expect(find.textContaining('穿越'), findsOneWidget);
    await tap(tester, find.text('下一幕'));
    expect(find.textContaining('查内姆少侠'), findsOneWidget);
    await tap(tester, find.text('下一幕'));
    expect(find.textContaining('主线任务'), findsOneWidget);
    for (final size in [const Size(320, 640), const Size(640, 320)]) {
      tester.view.physicalSize = size;
      await tester.pump();
      expect(find.bySemanticsLabel('鸳鸯刀'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tap(tester, find.text('进入小筑'));
    expect(find.text('查内姆 · 竹溪小筑'), findsOneWidget);
    expect(writes, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'invalid slot and write failures are visible, preserving the draft',
    (tester) async {
      slot = '{bad';
      rejectWrites = true;
      await launch(tester);
      expect(find.textContaining('无法读取存档'), findsOneWidget);
      await tap(tester, find.text('新游戏'));
      await tester.enterText(find.byType(TextField), '云雀');
      await tap(tester, find.text('进入江湖'));
      await tap(tester, find.text('确认覆盖'));
      expect(find.textContaining('无法保存新角色'), findsOneWidget);
      expect(slot, '{bad');
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '云雀',
      );
      expect(find.text('出门游历'), findsNothing);
      expect(find.text('跳过开场'), findsNothing);
    },
  );

  testWidgets('failed save and exit keeps the playable scene', (tester) async {
    await launch(tester);
    await tap(tester, find.text('继续游戏'));
    rejectWrites = true;
    await tap(tester, find.byTooltip('保存并退出'));
    expect(find.textContaining('存档写入失败'), findsOneWidget);
    expect(find.text('林澈 · 溪山村'), findsOneWidget);
    expect(find.text('新游戏'), findsNothing);
    expect(slot, original);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
