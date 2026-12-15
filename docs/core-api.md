# Prototype core API

Import `package:app_game_core/app_game_core.dart`. The pure Dart package lives at `app_lib/game_core/` and has no Flutter, Flame, storage, or network dependency. Its implementation is under `lib/src/`; consumers use the public entry point.

The root Flutter application composes this package with `app_game_player`, `app_game_storage`, `app_game_engine`, and `app_game_widget`. Package layout and dependency direction are documented in [workspace.md](workspace.md).

## Content and state

- `WorldContent.fromJson(Map<String, dynamic>)`: parses and validates the content pack.
- Content asset: `assets/content/prologue.json`.
- `content.id`, `content.version`, `content.title`, `content.startLocationId`.
- `content.locations`: `List<Location>` with `id`, `name`, `description`, `x`, `y` (normalized 0–1), `discoverFacts`, `requireFacts`, `lockedReason`.
- `content.events`: `List<StoryEvent>` with `id`, `locationId`, `title`, `text`, `choices`, `discoverFacts`, `requireFacts`, `repeatable`, `lockedReason`.
- `event.choices`: `List<StoryChoice>` with `id`, `text`, `requireFacts`, nullable `encounterId`, `effects`, and `onDefeat`.
- `content.encounters`: `List<Encounter>` with `id`, `name`, `description`, `enemyHp`, `enemyAttack`, `playerAttack`, `maxRounds`.
- `GameState.initial(content, {int seed = 20261211, PlayerProfile? player})` initializes at the content start location with the supplied or default protagonist.
- State fields: `contentId`, `contentVersion`, `locationId`, `hp`, `maxHp`, `rngState`, `turn`, immutable `player`, `facts`, `completedEvents`, `books`.
- `state.toJson()` and `GameState.fromJson(json, content: content)` support versioned save/restore. Invalid or incompatible saves throw `FormatException`.

The root application's `lib/bootstrap.dart` reads `assets/content/prologue.json` and passes the decoded value to `WorldContent.fromJson`. The core parses and validates the provided data; it does not read assets or files itself.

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

## Actions and transitions

- `TravelTo(locationId)`.
- `ChangeAppearance(player)` is accepted only at `home`. It preserves name, gender, and origin, and changes neither turns nor combat RNG. Attempts to change identity or use it elsewhere return the original state.
- `ChooseOption(eventId, choiceId, {BattleTactic tactic = BattleTactic.balanced})`.
- `enum BattleTactic { balanced, aggressive, defensive }`.
- `reduceGame(state, action, content)` returns `Transition` with `state`, `accepted`, `message`, nullable `battle`.
- Rejected actions return the original state unchanged.
- Event choices resolve atomically. A winning battle applies the choice's effects and completes a non-repeatable event. A defeat applies `onDefeat`, does not complete the event, and leaves recovery/retry available.
- Presentation state (selected event, map/scene screen, playback cursor/speed) lives outside `GameState`.

## Automatic battle

- `Transition.battle` is a `BattleReport` with `encounterId`, `enemyName`, `tactic`, `won`, `rounds`, `remainingHp`, `remainingEnemyHp`, `nextRngState`.
- Each `BattleRound` has `number`, `playerDamage`, `enemyDamage`, `playerHp`, `enemyHp`, `text`.
- The reducer completes the deterministic simulation immediately; the UI may play, accelerate, or skip its report. No per-round player action exists.
- Tactic labels/descriptions are provided by `battleTacticLabel(tactic)` and `battleTacticDescription(tactic)`.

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

## Test boundaries

The original rule tests live in `app_lib/game_core/test/engine_test.dart` and use the fixed fixture `test/fixtures/prologue.json` relative to that package. This fixture isolates rule behavior and is not shipped as runtime content. Root `test/` flow tests continue to exercise the actual application content at `assets/content/prologue.json`.

Run `dart run melos run test:dart` for pure Dart packages and `dart run melos run test:flutter` for Flutter packages and the root app. Run `dart run melos run test` for both. The content validator independently checks the runtime JSON; a passing fixture test alone does not validate edited game content.

## Sample route

A new game enters `home` (竹溪小筑) directly after creation. Read the letter (`home_letter` / `read`) once, rest repeatedly (`home_rest` / `rest`), or use the door to open the map and select `village`. The letter is optional for travel. At home, the portrait opens the appearance editor.

At `village`, hear a rumor (`village_rumor` / `listen`) and recover for free (`village_rest` / `rest`). The rumor reveals `inn`. At `inn`, choose to help (`inn_information` / `help`) or intimidate (`threaten`), unlocking `valley`. At `valley`, investigate (`valley_guard` / `challenge`) and resolve an automatic battle. Winning grants the prototype book and reveals `shrine`; defeat allows return to the village, recovery, and retry. At `shrine`, a follow-up event acknowledges the previous choice and book, proving a shared-state connection.

The sample is an original mechanics prototype, not a completed adaptation of a particular novel.
