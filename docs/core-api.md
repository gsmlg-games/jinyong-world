# Prototype core API

Import `package:app_game_core/app_game_core.dart`. The pure Dart package lives at `app_lib/game_core/` and has no Flutter, Flame, storage, or network dependency. Its implementation is under `lib/src/`; consumers use the public entry point.

The root Flutter application composes this package with `app_game_player`, `app_game_storage`, `app_game_engine`, and `app_game_widget`. Package layout and dependency direction are documented in [workspace.md](workspace.md).

## Content and state

- `WorldContent.fromJson(Map<String, dynamic>)`: parses and validates the content pack.
- `assembleCampaign` combines a validated prologue, the character catalog, fourteen `StorySource` records and the finale into one `WorldContent`. A prologue parsed in isolation has a null `campaign`.
- `content.id`, `content.version`, `content.title`, `content.startLocationId`.
- `content.locations`: `List<Location>` with `id`, `name`, `description`, `x`, `y` (normalized 0–1), `discoverFacts`, `requireFacts`, `lockedReason`.
- `content.events`: `List<StoryEvent>` with `id`, `locationId`, `title`, `text`, `choices`, `discoverFacts`, `requireFacts`, `repeatable`, `lockedReason`.
- `event.choices`: `List<StoryChoice>` with `id`, `text`, `requireFacts`, nullable `encounterId`, `effects`, and `onDefeat`.
- `content.encounters`: `List<Encounter>` with `id`, `name`, `description`, `enemyHp`, `enemyAttack`, `playerAttack`, `maxRounds`.
- `GameState.initial(content, {int seed = 20261211, PlayerProfile? player})` initializes at the content start location with the supplied or default protagonist.
- State fields: `contentId`, `contentVersion`, `locationId`, `hp`, `maxHp`, `rngState`, `turn`, immutable `player`, `campaignVersions`, `facts`, `completedEvents`, `books`.
- `state.toJson()` and `GameState.fromJson(json, content: content)` support versioned save/restore. Invalid or incompatible saves throw `FormatException`.

The app loads `assets/content/prologue.json`, `assets/content/finale.json`, and package JSON via `loadBundledContent()` in `lib/bootstrap.dart`. The app and the CLI validator use the same public package registry and pure assembler. Only the caller performs I/O.

## Player configuration

Import `package:app_game_player/app_game_player.dart`. This pure Dart package stores each game's selected configuration for the existing `character.player` identity. Static character design remains in `app_game_characters`.

- `PlayerProfile` holds `name`, `gender`, `origin`, `hairStyle`, `hairColor`, `skinColor`, `robeColor`, `sashColor`, and `innerColor`. It provides validated construction, `copyWith`, `toJson`, and `fromJson`.
- Names allow one to eight supported Han characters, ASCII letters, or digits. `playerNameError(value)` returns a validation message or `null`.
- `PlayerGender` selects male or female portraits and honorifics. `PlayerOrigin` selects swordsman, healer, or wanderer. Origins currently provide narrative labels without stat modifiers.
- `HairStyle` selects tied, loose, braided, or short hair. The five named palettes provide eight colors each, except skin with four. Each `PlayerSwatch` exposes a stable ID, label, and platform-independent RGB value.
- `randomizePlayerAppearance(player, seed)` returns a new cosmetic configuration using its explicit seed, preserving name, gender, and origin. It leaves combat RNG untouched.
- `renderPlayerText(text, player)` expands `{charname}`, `{honorific}`, and `{peer}` at the presentation boundary.

The root application renders two generated transparent portrait sheets with a fragment shader. Palette choices recolor hair, skin, robe, inner garment, and scarf independently. Appearance choices do not alter combat results.

## Read models

- `enum Availability { hidden, locked, available, completed }`.
- `locationAvailability(location, state)` and `eventAvailability(event, state)`.
- `eventsAtLocation(content, state)` returns the current location's visible, unfinished events, including locked events.
- `choiceAvailable(choice, state)`.
- `validateContent(content)` returns a list of human-readable validation errors; `fromJson` rejects invalid content.
- `nextPrologueEvent(content, state)` guides the player to the shrine. It returns null after completion.
- `story.chosenRoute(state)`, `story.nextEvent(state)` and `story.completed(state)` drive both the atlas and scene navigation. Each chapter contributes an opening and two mutually exclusive closing events.
- `campaign.partnerOf(story)` and `campaign.bondsWith(keeperId, state)` identify a second book guarded by the same character and count shared resolutions.
- `campaign.completedBooks(state)` counts distinct completed chapters with matching rewards and facts. The prologue fragment is excluded. `campaign.stageOf(state)` is null until all fourteen are finished.

## Actions and transitions

- `TravelTo(locationId)`.
- `ChangeAppearance(player)` is accepted only at `home`. It preserves name, gender, and origin, and changes neither turns nor combat RNG. Attempts to change identity or use it elsewhere return the original state.
- `ChooseOption(eventId, choiceId, {BattleTactic tactic = BattleTactic.balanced})`.
- `AdvanceFinale(stage, {tactic})` accepts the current tournament, departure or showdown exactly in order. Only this action can advance an active finale. The ending is terminal and may be saved.
- `enum BattleTactic { balanced, aggressive, defensive }`.
- `reduceGame(state, action, content)` returns `Transition` with `state`, `accepted`, `message`, and nullable `battle` and `arena` reports.
- Rejected actions return the original state unchanged.
- Event choices resolve atomically. A winning battle applies the choice's effects and completes a non-repeatable event. A defeat applies `onDefeat`, does not complete the event, and leaves recovery/retry available.
- Presentation state (selected event, map/scene screen, playback cursor/speed) lives outside `GameState`.

## Automatic battle

- `Transition.battle` is a `BattleReport` with `encounterId`, `enemyName`, `tactic`, `won`, `rounds`, `remainingHp`, `remainingEnemyHp`, `nextRngState`.
- Each `BattleRound` has `number`, `playerDamage`, `enemyDamage`, `playerHp`, `enemyHp`, `text`.
- The reducer completes the deterministic simulation immediately; the UI may play, accelerate, or skip its report. No per-round player action exists.
- Tactic labels/descriptions are provided by `battleTacticLabel(tactic)` and `battleTacticDescription(tactic)`.

### Finale

Collecting the last volume restores full health and starts `FinaleStage.tournament`. The tournament chains seven duels with the same tactic and carries health and RNG forward. Winning sets `finale.champion`. Departure restores health and sets `finale.departed` without a random draw. In the showdown, a single protagonist strikes the strongest remaining opponent and sweeps the others. All survivors can counter. Victory sets `finale.victory` and opens the ending.

`Transition.arena` carries an immutable `ArenaReport`. Each round records the target, player health, individual opponent health, incoming damage per opponent and narration. A defeat consumes the actual draws and one action, restores health and leaves the current stage open. Replaying the report submits no action.

## Application save boundary

`app_lib/game_storage/` exposes `package:app_game_storage/app_game_storage.dart`. It provides the application save envelope and local persistence around the core's state serialization:

- `encodeGameSave(state, tactic)` and `decodeGameSave(source, content)` preserve both rule state and the selected battle tactic.
- The application envelope retains `appSaveVersion: 1`; `decodeGameSave` rejects unsupported envelopes or invalid tactics with `FormatException`.
- `readLocalSave()` and `writeLocalSave(value)` use the existing key `jinyong_world.save.v1`.
- The startup menu offers 新游戏, 继续游戏, 角色浏览, and 退出. Continue is unavailable without a save and otherwise reads the local slot directly into its saved scene.
- New characters are saved when entering the world. Replacing an existing slot requires confirmation. Later progress uses 保存进度 or 保存并退出, with the latter returning to the main menu.
- Character browsing is read-only and displays the local character and eight portrait presets. On Web, exit opens an end page where the player can close the tab or return to the menu. No account service is involved.
- The root application supplies persistence functions to its screens. Display packages do not write saves.

The save key and both envelope and rule schema versions remain v1. `player` is an additive state field. A legacy save without it receives the default protagonist and retains its location and progress. A present but malformed or unsupported profile is rejected. The additive home content retains `jianghu_prologue` content version 1 and all previous IDs.

Campaign saves include a `campaignVersions` map with manifest and chapter versions for every story, the character catalog and the finale. Legacy saves may omit this map only before any campaign progress. Loading rejects incompatible versions, contradicting route choices, mismatched rewards and out-of-order milestones.

## Test boundaries

The original rule tests live in `app_lib/game_core/test/engine_test.dart` and use the fixed fixture `test/fixtures/prologue.json` relative to that package. This fixture isolates rule behavior and is not shipped as runtime content. Root `test/` campaign and UI tests read the actual packaged content. Arena simulations also run with `dart test -p vm,node test/arena_test.dart` inside the core package.

Run `dart run melos run test:dart` for pure Dart packages and `dart run melos run test:flutter` for Flutter packages and the root app. Run `dart run melos run test` for both. The content validator independently checks the runtime JSON; a passing fixture test alone does not validate edited game content.

## Sample route

A new game saves the initial state at `home` (竹溪小筑). With the campaign assembled, `JourneyScreen` then plays the skippable opening. The binding and fourteen titles are presentation only. Playback never writes the save or dispatches rule actions. Continuing an interrupted opening restores the saved scene directly. The standalone prologue has no campaign to introduce and goes straight to the scene.

Read the letter (`home_letter` / `read`) once, rest repeatedly (`home_rest` / `rest`), or use the door to open the map and select `village`. The letter is optional for travel. At home, the portrait opens the appearance editor.

At `village`, hear a rumor (`village_rumor` / `listen`) and recover for free (`village_rest` / `rest`). The rumor reveals `inn`. At `inn`, choose to help (`inn_information` / `help`) or intimidate (`threaten`), unlocking `valley`. At `valley`, investigate (`valley_guard` / `challenge`) and resolve an automatic battle. Winning grants the prototype book and reveals `shrine`; defeat allows return to the village, recovery, and retry. At `shrine`, a follow-up event acknowledges the previous choice and book, proving a shared-state connection.

After the shrine, open 天书脉络, select 飞狐外传, then travel to the village. Choose 核对药账 and visit the inn to finish the book. This unlocks an optional way to skip the sparring in 笑傲江湖. Complete the remaining volumes in any order, then win the tournament and the final showdown. These chapters are original short quests. Full-length adaptations remain future work.
