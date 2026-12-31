# Peacemaker — shared development instructions

- Godot 4, typed GDScript, GL Compatibility renderer. Keep code compatible with Godot 4.3+ unless both developers agree to raise the minimum.
- Create original game systems, UI, characters, art, and narrative. Do not copy another game's protected assets.
- Always inspect the latest `dev`, relevant files, and open work before starting. Create a task-specific feature branch; do not force-push, overwrite another developer's changes, or commit unfinished work to `main`.
- Keep scene files (.tscn), scripts (.gd), Godot UID files, and required asset source files tracked. Never commit .godot caches, exports, secrets, or machine-specific paths.
- Source identifiers and comments: English; current placeholder player-facing strings: Turkish. Localization is a later task.
- Keep modules decoupled; communicate through typed public methods and signals. Do not mutate GameState's private resource dictionary from other scripts.
- Coordinate changes to GameState, project settings, shared scenes, and shared interfaces before changing their contracts. Document changes in docs/architecture.md.
- Keep changes focused, run the README test commands, and mention untested behavior in the PR.
- Placeholder ownership: ChatGPT-side shelter/resources/UI; Claude-side characters/events/enemies. This is a proposed division, not a constraint if the developers agree otherwise.
