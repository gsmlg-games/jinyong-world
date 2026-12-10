# Prototype core API

Import `package:jinyong_world/core/engine.dart`. The core has no Flutter or Flame imports.

## Content and state

- `WorldContent.fromJson(Map<String, dynamic>)`: parses and validates the content pack.
- Content asset: `assets/content/prologue.json`.
- `content.id`, `content.version`, `content.title`, `content.startLocationId`.
- `content.locations`: `List<Location>` with `id`, `name`, `description`, `x`, `y` (normalized 0–1), `discoverFacts`, `requireFacts`, `lockedReason`.
- `content.events`: `List<StoryEvent>` with `id`, `locationId`, `title`, `text`, `choices`, `discoverFacts`, `requireFacts`, `repeatable`, `lockedReason`.
- `event.choices`: `List<StoryChoice>` with `id`, `text`, `requireFacts`, nullable `encounterId`, `effects`, and `onDefeat`.
- `content.encounters`: `List<Encounter>` with `id`, `name`, `description`, `enemyHp`, `enemyAttack`, `playerAttack`, `maxRounds`.
- `GameState.initial(content, {int seed = 20261211})`.
- State fields: `contentId`, `contentVersion`, `locationId`, `hp`, `maxHp`, `rngState`, `turn`, immutable `facts`, `completedEvents`, `books`.
- `state.toJson()` and `GameState.fromJson(json, content: content)` support versioned save/restore. Invalid or incompatible saves throw `FormatException`.

## Read models

- `enum Availability { hidden, locked, available, completed }`.
- `locationAvailability(location, state)` and `eventAvailability(event, state)`.
- `eventsAtLocation(content, state)` returns the current location's visible, unfinished events, including locked events.
- `choiceAvailable(choice, state)`.
- `validateContent(content)` returns a list of human-readable validation errors; `fromJson` rejects invalid content.

## Actions and transitions

- `TravelTo(locationId)`.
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

## Sample route

At `village`, hear a rumor (`village_rumor` / `listen`) and recover for free (`village_rest` / `rest`). The rumor reveals `inn`. At `inn`, choose to help (`inn_information` / `help`) or intimidate (`threaten`), unlocking `valley`. At `valley`, investigate (`valley_guard` / `challenge`) and resolve an automatic battle. Winning grants the prototype book and reveals `shrine`; defeat allows return to the village, recovery, and retry. At `shrine`, a follow-up event acknowledges the previous choice and book, proving a shared-state connection.

The sample is an original mechanics prototype, not a completed adaptation of a particular novel.
