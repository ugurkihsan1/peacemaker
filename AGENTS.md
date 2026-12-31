# Peacemaker — shared development instructions

- Godot 4, GDScript, GL Compatibility renderer. The baseline is the team's supplied Kapıdakiler v5 HTML prototype, kept unchanged in `reference/kapidakiler-surum-5.html`. Do not revert to the removed initial placeholder project.
- Preserve the source game's working rules and data unless a developer explicitly requests a change. Original game art, UI and characters can be redesigned later.
- Read latest `dev`, relevant files and existing PRs before starting. Create a task-specific feature branch; do not force-push, overwrite parallel changes or commit unfinished work to `main`.
- Keep scenes, scripts, UIDs, required assets and data tracked. Never commit .godot caches, local previews, exports, credentials or machine-specific paths.
- Source identifiers/comments English; player-facing text Turkish. Localization can be introduced later.
- `GameState` owns simulation state and commands. The UI and stage renderer must remain separate from the simulation; use its public methods. Do not duplicate the simulation in UI scripts.
- Coordinate changes to GameState, project settings, shared scenes and interfaces before changing contracts. Document them in docs/architecture.md.
- Run simulation and UI smoke tests in an isolated user data directory and note untested behavior in the PR.
- Feature ownership is negotiated between developers, not hard-coded.
