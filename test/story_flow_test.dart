import 'package:app_game_core/app_game_core.dart';
import 'package:app_game_storage/app_game_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jinyong_world/bootstrap.dart';
import 'package:jinyong_world/screens/game/journey_screen.dart';
import 'package:jinyong_world/screens/story/story_atlas.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_walk.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late WorldContent world;
  late Campaign campaign;
  late String slot;
  late bool failSave;

  setUpAll(() async {
    world = await loadBundledContent();
    campaign = world.campaign!;
  });

  Finder byKey(String id) => find.byKey(ValueKey(id));

  void viewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> tap(WidgetTester tester, Finder child) async {
    await tester.ensureVisible(child);
    await tester.tap(child);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();
  }

  Future<void> launch(WidgetTester tester, GameState state, Size size) async {
    viewport(tester, size);
    slot = encodeGameSave(state, BattleTactic.defensive);
    failSave = false;
    await tester.pumpWidget(
      MaterialApp(
        home: JourneyScreen(
          content: world,
          readSave: () async => slot,
          writeSave: (value) async {
            if (failSave) throw StateError('The slot cannot be written.');
            slot = value;
          },
        ),
      ),
    );
    await tester.pump();
    await tap(tester, find.text('继续游戏'));
  }

  testWidgets(
    'the graph fits, pans and zooms, and inspection never takes a turn',
    (tester) async {
      viewport(tester, const Size(1100, 740));
      final state = GameState.initial(world);
      final before = state.toJson();
      await tester.pumpWidget(
        MaterialApp(
          home: StoryAtlas(content: world, state: state),
        ),
      );
      for (final book in campaign.stories) {
        expect(byKey('book-${book.bookId}').hitTestable(), findsOneWidget);
      }
      for (final stage in FinaleStage.values) {
        expect(byKey('stage-${stage.name}').hitTestable(), findsOneWidget);
      }
      expect(find.text('100%'), findsOneWidget);
      final origin = tester.getCenter(find.text('飞狐外传'));
      await tap(tester, find.byTooltip('放大'));
      expect(find.text('125%'), findsOneWidget);
      await tap(tester, find.byTooltip('缩小'));
      expect(find.text('100%'), findsOneWidget);
      await tester.drag(byKey('story-canvas'), const Offset(48, 31));
      await tester.pump();
      expect(tester.getCenter(find.text('飞狐外传')), isNot(origin));
      await tap(tester, find.byTooltip('适应画布'));
      expect(tester.getCenter(find.text('飞狐外传')), origin);
      await tap(tester, find.text('飞狐外传'));
      expect(find.textContaining('先过序章'), findsOneWidget);
      await tap(tester, byKey('story-node-2'));
      expect(find.textContaining('先获《笑傲江湖》可免切磋'), findsOneWidget);
      await tap(tester, byKey('related-story'));
      expect(find.text('笑傲江湖'), findsWidgets);
      await tap(tester, byKey('related-story'));
      expect(find.text('飞狐外传'), findsWidgets);
      await tap(tester, find.byTooltip('下一本'));
      expect(find.text('雪山飞狐'), findsWidgets);
      await tap(tester, find.byTooltip('返回总览'));
      expect(byKey('follow-prologue'), findsOneWidget);
      expect(state.toJson(), before);
    },
  );

  testWidgets(
    'phone and landscape show branches, and disabled nodes explain the last book',
    (tester) async {
      viewport(tester, const Size(390, 844));
      final state = collected(world, 13);
      await tester.pumpWidget(
        MaterialApp(
          home: StoryAtlas(content: world, state: state),
        ),
      );
      for (final size in [
        const Size(390, 844),
        const Size(720, 360),
        const Size(320, 640),
      ]) {
        tester.view.physicalSize = size;
        await tester.pump();
        await tap(tester, byKey('stage-tournament'));
        expect(find.text('尚缺 1 本天书'), findsOneWidget);
        await tap(tester, find.text('返回图谱'));
        await tap(tester, find.text('鸳鸯刀'));
        await tap(tester, byKey('story-node-1'));
        expect(byKey('follow-story').hitTestable(), findsOneWidget);
        await tap(tester, find.byTooltip('返回总览'));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'a clue directs travel and the selected route survives a manual save',
    (tester) async {
      await launch(tester, afterPrologue(world), const Size(390, 844));
      final first = campaign.stories.first;
      await tap(tester, byKey('open-atlas'));
      await tap(tester, find.text(first.title));
      await tap(tester, byKey('follow-story'));
      await tap(tester, find.text('核对药账 · 听雨客栈'));
      expect(byKey('follow-next'), findsOneWidget);
      await tap(tester, find.byTooltip('保存进度'));
      final saved = decodeGameSave(slot, world).state;
      expect(first.chosenRoute(saved), first.routes.first);
      expect(first.completed(saved), isFalse);
      await tap(tester, byKey('open-atlas'));
      await tap(tester, find.text(first.title));
      await tap(tester, byKey('story-node-2'));
      expect(find.textContaining('你已选择「核对药账」'), findsOneWidget);
      await tap(tester, byKey('follow-story'));
      await tap(tester, find.text('请掌柜当众读账'));
      await tap(tester, find.byTooltip('保存并退出'));
      final finished = decodeGameSave(slot, world).state;
      expect(first.completed(finished), isTrue);
      expect(finished.locationId, 'inn');
      await tap(tester, find.text('继续游戏'));
      await tap(tester, byKey('open-atlas'));
      expect(find.text('已获 1 / 14'), findsOneWidget);
      await tap(tester, find.text(first.title));
      expect(find.text('《飞狐外传》已入卷'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('the graph remembers when a shared keeper waived a duel', (
    tester,
  ) async {
    final story = campaign.stories.first;
    final friend = campaign.partnerOf(story);
    final acquaintance = collect(world, afterPrologue(world), friend);
    final clue = visit(world, acquaintance, story.opening, 'b');
    await launch(tester, clue, const Size(390, 844));
    await tap(tester, byKey('open-atlas'));
    await tap(tester, find.text(story.title));
    await tap(tester, byKey('follow-story'));
    await tap(tester, find.text('凭旧识免去切磋'));
    await tap(tester, find.byTooltip('保存并退出'));
    final state = decodeGameSave(slot, world).state;
    expect(state.rngState, clue.rngState);
    expect(campaign.completedBooks(state), 2);
    await tap(tester, find.text('继续游戏'));
    await tap(tester, byKey('open-atlas'));
    await tap(tester, find.text(story.title));
    expect(find.text('旧识免战 · 断霞谷'), findsOneWidget);
    expect(find.text('凭旧识免战'), findsOneWidget);
    expect(find.text('切磋获胜'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'winning the last book in a duel reveals the tournament only after playback',
    (tester) async {
      final story = campaign.stories.last;
      final rested = visit(
        world,
        collected(world, 13),
        world.eventById('village_rest')!,
        'rest',
      );
      final clue = visit(world, rested, story.opening, 'b');
      await launch(tester, clue, const Size(1040, 730));
      await tap(tester, byKey('open-atlas'));
      await tap(tester, find.text(story.title));
      await tap(tester, byKey('follow-story'));
      await tap(tester, find.textContaining('· 自动交锋'));
      expect(byKey('advance-tournament'), findsNothing);
      await tap(tester, find.text('查看结果'));
      await tap(tester, find.text('继续行走江湖'));
      expect(byKey('advance-tournament'), findsOneWidget);
      await tap(tester, byKey('open-atlas'));
      await tap(tester, find.text(story.title));
      expect(find.text('切磋获胜'), findsOneWidget);
      expect(find.text('凭旧识免战'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'the last volume opens the finale, replays do not re-settle, and the ending reloads',
    (tester) async {
      final initial = collected(world, 13);
      await launch(tester, initial, const Size(1040, 730));
      final last = campaign.stories.last;
      await tap(tester, byKey('open-atlas'));
      await tap(tester, find.text(last.title));
      await tap(tester, byKey('follow-story'));
      await tap(
        tester,
        find.textContaining('${last.opening.choices.first.text} ·'),
      );
      await tap(tester, byKey('follow-next'));
      await tap(tester, find.text(last.routes.first.choices.first.text));
      expect(byKey('advance-tournament'), findsOneWidget);
      await tap(tester, byKey('advance-tournament'));
      expect(find.text('武林大会 · 第 1 擂'), findsOneWidget);
      expect(find.text('临行辞别'), findsNothing);
      await tap(tester, find.text('暂停'));
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('已胜 0 / 7'), findsOneWidget);
      await tap(tester, find.text('查看结果'));
      expect(find.text('已胜 7 / 7'), findsOneWidget);
      await tap(tester, find.text('重看战报'));
      await tap(tester, find.text('加速'));
      await tap(tester, find.text('查看结果'));
      await tap(tester, byKey('leave-arena'));
      await tap(tester, byKey('advance-departure'));
      await tap(tester, find.byTooltip('保存进度'));
      final beforeBattle = decodeGameSave(slot, world).state;
      expect(campaign.stageOf(beforeBattle), FinaleStage.showdown);
      expect(beforeBattle.turn, collect(world, initial, last).turn + 2);
      tester.view.physicalSize = const Size(390, 844);
      await tester.pump();
      await tap(tester, byKey('advance-showdown'));
      expect(find.text('独战天下 · 一对七'), findsOneWidget);
      await tap(tester, find.text('查看结果'));
      await tap(tester, byKey('leave-arena'));
      expect(find.text('江湖再见'), findsOneWidget);
      failSave = true;
      await tap(tester, byKey('advance-ending'));
      expect(find.textContaining('存档写入失败'), findsOneWidget);
      expect(decodeGameSave(slot, world).state.turn, beforeBattle.turn);
      failSave = false;
      await tap(tester, byKey('advance-ending'));
      final end = decodeGameSave(slot, world).state;
      expect(campaign.stageOf(end), FinaleStage.ending);
      expect(end.turn, beforeBattle.turn + 1);
      await tap(tester, find.text('角色浏览'));
      expect(find.textContaining('终章 · 江湖再见'), findsOneWidget);
      await tap(tester, find.text('返回主菜单'));
      await tap(tester, find.text('继续游戏'));
      expect(find.text('江湖再见'), findsOneWidget);
      await tap(tester, byKey('open-atlas'));
      expect(find.text('已获 14 / 14'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
