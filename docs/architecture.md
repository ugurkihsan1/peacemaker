# Peacemaker architecture — Kapıdakiler v5 native port

## Source of truth

The supplied original browser prototype is archived verbatim at `reference/kapidakiler-surum-5.html`. The Godot project is the next development baseline. It uses the source's gameplay rules, timers, rooms, resource values, character definitions, relationships and route structure. It does not run the HTML inside a browser.

## Modules

- `project.godot`: starts `scenes/game/game.tscn`, autoloads GameState.
- `data/kapidakiler.json`: original character, location, resource, weather, relationship, room, weapon and event definitions extracted from the reference.
- `data/visuals.json`: original palette.
- `scripts/core/game_state.gd`: native simulation and persistent state.
- `scripts/game/game.gd`: controls and HUD, setup, events, migration, help and end screen.
- `scripts/game/stage.gd`: draws the environment, shelter and actors. Converts input to world coordinates for hit-testing and drag/drop.
- `scripts/game/survivor_pose.gd`: animates limbs using distances between simulation positions and the current activity. Idle breathing and environmental effects use a separate visual clock. Pose state is local to the renderer.
- `scripts/game/character_card.gd`: character portrait/needs cards.
- `assets/characters/`, `assets/rooms/`, `assets/vehicles/`: original SVG artwork from the prototype. The renderer draws layered scenery and rooms with Godot primitives and the original SVG furnishings. It places sleeping actors in individual bed slots and uses the same rectangles for input.
- `tests/`: simulation and scene smoke tests, plus a two-stop integration journey with a protective test fixture.
- `tools/extract_reference.cjs`: development-only script to regenerate extracted data/assets from the trusted archived HTML. Never needed at Godot runtime.

## Middle floor

The pantry (Kiler) and radio room (Telsiz) retain the saved room IDs `kapiL` and `kapiR` and slots 3 and 5. They show existing stock levels and scout return timers. Selecting a guard from either room uses the normal assignment command and keeps repair costs, fence combat and automatic defense in GameState.

## Equipment and movement

`GameState.start` gives the first selected survivor one axe. Loading a save or moving camps preserves existing equipment. During play, the weapon button emits `weapon_pressed`. The next portrait or weapon tap invokes `give_weapon` for a transfer or swap. Tapping the source again cancels. Survivors outside the shelter cannot exchange weapons.

Enemy pursuit uses `LAD` for every vertical step. Horizontal movement resumes on a landing in `FY`. The renderer draws the central ladder even in unfinished rooms and animates climbing from the vertical position.

## Core API

Selection: `new_selection`, `toggle_selection`, `start`.
Simulation: `tick(dt)`, `assign`, `build`, `send_out`, `auto_day`, `auto_defense`, `give_weapon`, `throw_molotov`, `wake_guard`, `use_medicine(id, "sargi"|"agri")`, `repair_pistol`, `carve_name`, `open_plan`, `choose_night`, `confirm_plan`.
Queries for the view: `returns_late`, `can_repair_pistol`, `unmourned`, `jewel_tribute`.
Events: `ask_guest`, `answer_guest`, `gang_decision`.
Migration: `toggle_passenger`, `change_load`, `upgrade_car`, `migrate`.
Persistence: `save_game`, `load_game`; Godot-local save, not compatible with browser localStorage.

`s` is the simulation snapshot. Modes: `sec` (character selection), `oyun` (playing), `goc` (migration), `son` (end). The compact keys are retained for easier comparison with the canonical HTML. `data` contains immutable design definitions. The view reads these dictionaries but uses commands for mutations other than UI selection and focus. The simulation clock pauses for decisions, help and manual pause; UI selection slows time as in the original.

## Empty rooms

`assign` accepts any room except the workshop. People in an empty room wait there, keep their normal needs and count as idle (`waiting`), so automatic work can pick them up. `build` prefers whoever already stands in the room. In the view, a selected person plus an empty room means "go"; by day the build menu then opens for that room.

## Exhaustion and shared items

This goes beyond the v5 reference. Tuning values are constants at the top of `game_state.gd`.

- **Guards:** `on_guard` covers both fence rooms, built or not, and an armed tower guard at night. They do not leave to eat or sleep, and hunger does not hurt them until morning. Fighting drains energy faster (`FIGHT_DRAIN`) and each expedition costs `TRIP_FATIGUE`.
- **Watchtower:** `buildable` offers it only on the top floor (`sees_outside`). Its shooter hits only ground-level zombies outside the fences (`x < XL` or `x > XR`), never inside the shelter. A tower left on a lower floor by an old save cannot shoot, and its occupant is not a guard.
- **Night plan:** `DUSK` seconds before dark `open_plan` sets `s.planning`, which stops `tick` like a visitor does. `choose_night(id, "yatak"|"yer"|"nobet")` fills `s.plan`; repeating `"nobet"` moves to the next of `posts(x)`. `confirm_plan` needs a pick for everyone in the team. Picks start empty every evening; reopening the plan the same evening keeps them. `x.rest` holds the sleeping place until morning, and sleepers never count as guards. People outside take their post on return.
- **Sleep:** one sleeping area has `BEDS` beds (`x.bed`), by day and by night. Others sleep on the floor by the campfire, at about half speed and without healing. At night both rates are scaled by `NIGHT_REST`. When a fence falls `wake_side` rouses all sleepers and sends the armed ones to that fence.
- **Day length:** `DAY` is 90 seconds and `NIGHT` 42. Daytime hunger, energy and morale loss are multiplied by `DAY_PACE`, so a day costs what it did at 62 seconds. Stranger and gang visits scale with `DAY`. Expeditions take `TUNING.trip` (1.45) times as long, in step with the day. Production, building and truck repair times are unchanged, so the truck is finished in fewer days than with the 62-second day.
- **Person states:** at zero energy a guard who has not exchanged blows for two seconds enters `doze`. Anyone in a fight enters `down` at most once per `tot`. A teammate in `tasi` pulls them inside, where `safe` keeps enemies from targeting them. Until then they can be killed. Other new states are `sar` (bandaging), `oku` (reading), `tamir` (pistol repair) and `anma` (carving). `free_person` rejects `doze`, `down` and `sar`.
- **Shared stock:** `s.med` (`sargi`, `agri`), `s.jewel`, `s.broken` (broken pistols), `s.book` and `s.wall` (carved names). They travel to the next camp without using load capacity.
- **Scouting:** `data/scouting.json` holds places, stocks, danger levels and tuning. `settle` fills `s.places` for the current stop, and `haul` takes the load out of it on return; nothing refills. `send_out(id, place)` accepts a place ID or `sweep`, which never runs out. `"part"` is an alias for the place of the next truck part: `x.part` marks that trip, which carries less and takes longer. Danger sets the opening day, injury odds, travel time and extra load. The view reads `scout_places`, `can_scout`, `injury_chance`, `may_die`, `trip_time` and `returns_late`, and pauses the simulation while the list is open. The first trip finds the book and the second a broken pistol.
- **Tribute:** `gang_decision("mucevher")` pays with jewels first, each worth `JEWEL_VALUE` food.
- **Saves:** the version stays 6. `load_game` merges `ITEM_DEFAULTS` and `PERSON_DEFAULTS` into older saves. Add new persistent fields there.
- **View:** the `uyukla` (slumped) and `yat` (lying) acts are drawn by tilting the existing pose. The Bakım page holds medicine and campfire commands.

## Scope and follow-up

The prototype logic is native GDScript. The currently used source gameplay is ported; the HTML's inactive standalone EV event definitions are preserved as data. Some presentation-level details are approximate: generated guests reuse archetype sprites, pose animations and transient browser effects are simplified, and network fonts are replaced with Godot's fallback font. Full visual parity and mobile touch QA are not claimed. Godot 4.8 headless smoke tests cover the main mechanics; actual Windows/macOS rendering and a full-length manual playthrough remain to be tested. Future refactoring may split the core into independent character, construction, event and enemy systems while retaining public contracts.

## Shelter rendering

The 1280×720 logical canvas opens at 1152×648 on desktop with high-DPI support. The seven active room textures use 552-pixel-wide SVG imports with mipmaps. Structural graphics, lamps and beds are drawn at runtime. For stage areas up to 650,000 physical pixels, a 2D SubViewport renders at twice the display width and height and is sampled back into the stage. Larger views use the native canvas to bound the GPU cost. The stage uses the viewport stretch transform to choose between these paths. HUD elements and pointer hit tests stay in the original control hierarchy.

## Mobile-first layout
The project uses a 1280×720 logical landscape canvas with expanding aspect ratio and canvas-items scaling. HUD controls, cards and task buttons are touch-sized; the stage scales independently, keeping its world coordinates and hit-testing intact. The selection screen uses a decorative forest header and five columns in landscape and two on narrow screens. Wide screens combine the HUD rows. Independent horizontal scaling widens room walls while keeping actors, furniture, ladders and bunks proportional. The stage maps bed hits back to world coordinates. Camp and migration rosters wrap into two compact rows for groups larger than five. During play the speed button cycles between 1×, 2× and pause. The bottom bar shows the camp name and headcount or a short notification when idle. Selecting an available survivor reveals direct room assignment and scouting buttons. The upper-right arrow slides the portrait roster in from the right. Selecting portraits and assigning tasks keep it open until the arrow is tapped again. A separate Bilgi button opens a detail panel with independent character navigation. GameState clears routine needs speech during attacks and fights while preserving alerts. Room and task drawers overlay the stage without resizing it. Task buttons use fixed grids with separate room and scouting views. Speech bubbles fit the speaker's text. Selecting a survivor scales simulation time to 75% of the current speed. Tapping the landscape dismisses the selection. Bedrooms draw two bunks by default and add berths as needed. The camera expands floor height on tall screens with uniform scaling for characters. It fits both fences and uses the same transform for drawing and input. Visitor, gang and end panels overlap the fixed shelter, with scrolling for overflow. Migration retains its separate travel layout. Mobile safe-area insets are applied on native devices. Tap a character then a room or task; card drag/drop is desktop-only so touch gestures remain available for the panel. Only equipped survivors can attack zombies. Axes work in close combat, firearms also work from towers. Unarmed survivors can still repair fences. Raider melee, communal Molotov stock and weapon discovery are unchanged. Weapon poses and enemy reactions use simulation time. The layout test checks landscape, portrait and tablet geometry in headless Godot; real Android/iOS rendering and gestures are not yet verified.

## Four rooms per floor
GameState.ROOM_ORDER maps the visual grid to stable room IDs. The top floor uses 0, 1, 9, 2, the middle uses 3, 4, 10, 5 and the bottom uses 6, 7, 11, 8. The center ladder stays at x = 200. Fence stations retain IDs 3 and 5. The stage uses this order for hit testing and GameState.room_x and floor_y for placement. Furniture scales separately within each cell.

Loading a version 6 save with nine rooms appends three empty slots in memory. Existing jobs, saved construction and return destinations keep their IDs. New camps have seven build sites and five unique buildable types. Two sites remain available after all types are built. Older builds cannot address IDs 9 through 11.

## First stop and the garage

New first-stop games use a repair dictionary in GameState. Existing saves without it retain their previous campaign rules. Room 4 contains the fire and room 8 contains the truck. Stations 3 and 5 are build sites for the left pantry and right radio. Both are guard posts from the start because `fence_side` uses the room ID; building them raises repair from `BARE_REPAIR` to full speed. Other sites share the general build list, including the bedroom and kitchen. Eating and resting fall back to the fire until those rooms exist. Later stops keep their previous defaults.

Truck parts lie in the scouting places; see "Exhaustion and shared items". Only one part can be in transit. Two returns unlock one repair stage. A survivor working in the garage consumes three materials once per stage and advances the saved progress. The first stop continues beyond its third dawn with capped enemy growth. After four stages the garage action calls arrive to unlock the pickup and the existing migration flow. The HUD reads the objective from GameState. Smoke, vehicle art and the ramp are presentation only.
