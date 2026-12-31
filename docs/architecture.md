# Architecture (initial draft)

## Design

Peacemaker is an original, stylized 2D shelter-survival management game. The current playable screen is a temporary prototype, not the final art direction.

## Modules

- `scripts/core/game_state.gd`: autoload GameState, owner of shared clock and inventory.
- `scripts/shelter/`, `scenes/shelter/`: shelter rooms, construction and its placeholder interface.
- `scripts/characters/`: character data, needs and tasks (planned).
- `scripts/events/`: event definitions and choices (planned).
- `scripts/enemies/`: threat and attack simulation (planned).
- `assets/`: original game assets (planned).
- `tests/`: headless smoke tests.

## GameState contract

Resources: `food`, `water`, `materials` (nonnegative integers).
- `get_resource(key)` reads an amount.
- `can_afford(cost)`, `spend(cost)` support a Dictionary such as `{"materials": 3}`; spend is all-or-nothing.
- `add_resource(key, amount)` adjusts an amount, rejecting negative totals and unknown keys.
- `set_speed(value)`: 0.0, 1.0, 2.0.
- `day`, `elapsed_seconds`, `clock_minutes()`, `is_night()` are readable clock state.
- `resources_changed`, `clock_changed`, `speed_changed` notify views.

No character/event system should write the resource dictionary directly. Future mechanics may introduce domain signals for hour/day changes and a centralized save format. No save/load or ongoing consumption is implemented yet.

## Next milestone

Character assignment, daily resource production and consumption, event choices, nighttime threats, and save/load. Add these through independent modules and agree on any shared API changes before integration.
