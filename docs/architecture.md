# Peacemaker architecture — Kapıdakiler v5 native port

## Source of truth

The supplied original browser prototype is archived verbatim at `reference/kapidakiler-surum-5.html`. The Godot project is the next development baseline. It uses the source's gameplay rules, timers, rooms, resource values, character definitions, relationships and route structure. It does not run the HTML inside a browser.

## Modules

- `project.godot`: starts `scenes/game/game.tscn`, autoloads GameState.
- `data/kapidakiler.json`: original character, location, resource, weather, relationship, room, weapon and event definitions extracted from the reference.
- `data/visuals.json`: original palette.
- `scripts/core/game_state.gd`: native simulation and persistent state.
- `scripts/game/game.gd`: controls and HUD, setup, events, migration, help and end screen.
- `scripts/game/stage.gd`: temporary renderer, hit-testing, movement display and drag/drop.
- `scripts/game/character_card.gd`: character portrait/needs cards.
- `assets/characters/`, `assets/rooms/`, `assets/vehicles/`: SVG artwork extracted from the supplied HTML. Visuals can be replaced independently.
- `tests/`: simulation and scene smoke tests, plus a two-stop integration journey with a protective test fixture.
- `tools/extract_reference.cjs`: development-only script to regenerate extracted data/assets from the trusted archived HTML. Never needed at Godot runtime.

## Core API

Selection: `new_selection`, `toggle_selection`, `start`.
Simulation: `tick(dt)`, `assign`, `build`, `send_out`, `auto_day`, `auto_defense`, `give_weapon`, `throw_molotov`.
Events: `ask_guest`, `answer_guest`, `gang_decision`.
Migration: `toggle_passenger`, `change_load`, `upgrade_car`, `migrate`.
Persistence: `save_game`, `load_game`; Godot-local save, not compatible with browser localStorage.

`s` is the simulation snapshot. Modes: `sec` (character selection), `oyun` (playing), `goc` (migration), `son` (end). The compact keys are retained for easier comparison with the canonical HTML. `data` contains immutable design definitions. The view reads these dictionaries but uses commands for mutations other than UI selection and focus. The simulation clock pauses for decisions, help and manual pause; UI selection slows time as in the original.

## Scope and follow-up

The prototype logic is native GDScript. The currently used source gameplay is ported; the HTML's inactive standalone EV event definitions are preserved as data. Some presentation-level details are approximate: generated guests reuse archetype sprites, pose animations and transient browser effects are simplified, and network fonts are replaced with Godot's fallback font. Full visual parity and mobile touch QA are not claimed. Godot 4.8 headless smoke tests cover the main mechanics; actual Windows/macOS rendering and a full-length manual playthrough remain to be tested. Future refactoring may split the core into independent character, construction, event and enemy systems while retaining public contracts.

## Mobile-first layout
The project uses a 540×960 logical portrait canvas with expanding aspect ratio and canvas-items scaling. HUD controls, cards and task buttons are touch-sized; the stage scales independently, keeping its world coordinates and hit-testing intact. Character strips scroll horizontally; the lower detail, event and migration panels scroll vertically. Mobile safe-area insets are applied on native devices. Tap a character then a room or task; card drag/drop is desktop-only so touch swipes can scroll. Movement/needs/combat data and timers are unchanged. The layout test checks portrait and tablet geometry in headless Godot; real Android/iOS rendering and gestures are not yet verified.
