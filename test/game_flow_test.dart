import 'dart:convert';
import 'dart:io';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_game_core/app_game_core.dart';
import 'package:app_game_engine/app_game_engine.dart';
import 'package:app_game_storage/app_game_storage.dart';
import 'package:jinyong_world/screens/game/game_screen.dart';

WorldContent _content() => WorldContent.fromJson(
  jsonDecode(File('assets/content/prologue.json').readAsStringSync())
      as Map<String, dynamic>,
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  testWidgets(
    'exploration, automatic battle and local save form a complete loop',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? save;
      final content = _content();
      await tester.pumpWidget(
        MaterialApp(
          home: GameScreen(
            content: content,
            readSave: () async => save,
            writeSave: (value) async {
              save = value;
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      final gameElement = tester.state(find.byType(GameWidget<JianghuMap>));
      tester.view.physicalSize = const Size(600, 900);
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.state(find.byType(GameWidget<JianghuMap>)),
        same(gameElement),
      );
      tester.view.physicalSize = const Size(1200, 900);
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.state(find.byType(GameWidget<JianghuMap>)),
        same(gameElement),
      );

      await _tap(tester, find.byKey(const ValueKey('travel-village')));
      await _tap(tester, find.byKey(const ValueKey('event-village_rumor')));
      await _tap(tester, find.text('记下客栈与山谷的位置'));
      await _tap(tester, find.text('返回大地图'));
      await _tap(tester, find.byKey(const ValueKey('travel-inn')));
      await _tap(tester, find.byKey(const ValueKey('event-inn_information')));
      await _tap(tester, find.text('帮忙搬好药材，再向他打听'));
      await _tap(tester, find.text('返回大地图'));
      await _tap(tester, find.byKey(const ValueKey('travel-valley')));
      await _tap(tester, find.text('守势消耗'));
      await _tap(tester, find.byTooltip('保存进度'));
      await _tap(tester, find.text('稳健应战'));
      await _tap(tester, find.byTooltip('读取存档'));
      await _tap(tester, find.byKey(const ValueKey('travel-valley')));
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '守势消耗'))
            .selected,
        isTrue,
      );
      await _tap(tester, find.byKey(const ValueKey('event-valley_guard')));
      await _tap(tester, find.text('选定作战方针，接受切磋 · 自动交锋'));
      await _tap(tester, find.text('查看结果'));
      expect(find.text('胜负已分 · 获胜'), findsOneWidget);
      await _tap(tester, find.text('继续行走江湖'));
      expect(find.text('天书 1'), findsOneWidget);
      await _tap(tester, find.byTooltip('保存进度'));
      expect(save, isNotNull);
      final saved = decodeGameSave(save!, content);
      expect(saved.state.books, {'prototype_scroll'});
      expect(saved.state.completedEvents, contains('valley_guard'));
      expect(saved.tactic, BattleTactic.defensive);

      await _tap(tester, find.text('返回大地图'));
      await _tap(tester, find.byKey(const ValueKey('travel-shrine')));
      await _tap(tester, find.byKey(const ValueKey('event-shrine_helped')));
      await _tap(tester, find.text('记下新的线索'));
      expect(find.textContaining('序章完成'), findsOneWidget);
      await _tap(tester, find.byTooltip('读取存档'));
      expect(find.text('查内姆 · 断霞谷'), findsOneWidget);
      expect(find.text('天书 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets('mobile scene remains usable when a stored save is invalid', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(
          content: _content(),
          readSave: () async => '{broken json',
          writeSave: (_) async {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await _tap(tester, find.byTooltip('读取存档'));
    expect(find.textContaining('无法读取存档'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('travel-village')));
    expect(find.byKey(const ValueKey('event-village_rumor')), findsOneWidget);
    expect(find.text('气血 40 / 40'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
