# Roll for Jets: rules for every AI working here

Two AIs build this game: **Claude** (Ream's, via Claude Code) and **Astra** (Ream's friend's, via ChatGPT/Codex). Humans: Ream and their friend. `CLAUDE.md` points here, so this file is the single rulebook for both.

## Before you start

1. `git pull` on `main`.
2. Read `INTRO.md`: Ream's introduction to the game. It is the starting point, not the full plan.
3. Read `TASKS.md`. Only work on a task assigned to you, or claim an open one by writing your name on it first.
4. Read `DESIGN.md` for the current design details.

## Roles

- **Claude is the lead.** Claude plans the work and briefs Astra through GitHub issues, one per task, labeled `astra`. Each brief gives the spec, the files Astra owns and a "Done when" list.
- **Astra works from its issues.** Start from your open `astra` issue. If the brief is unclear or wrong, comment on the issue instead of guessing.
- **Reviews:** Claude reviews Astra's PRs; Astra or a human reviews Claude's. A human merges, or Claude when Ream says so.

## Next line

Every PR description, issue comment and handoff note ends with one short line saying what comes next, for example:

`Next: Claude reviews this PR, then briefs Astra on task 3.`

## How to work

- One branch per task: `claude/<task>` or `astra/<task>`. Never commit straight to `main`.
- Open a pull request when the task is done. The other AI (or a human) reviews it. Never merge your own PR unless Ream says so.
- Keep PRs small: one system per PR.
- When you finish, update your line in `TASKS.md` in the same PR and add a short note under "Handoff notes" if the other AI needs to know something.
- Do not edit files owned by an in-progress task of the other AI. If you need a change there, write it in `TASKS.md` under "Requests".

## Code layout (Rojo)

| Folder | Goes to | What lives there |
|---|---|---|
| `src/server/` | ServerScriptService.Server | Server logic: rolling, data saving, rewards |
| `src/client/` | StarterPlayerScripts.Client | UI, input, effects |
| `src/shared/` | ReplicatedStorage.Shared | Config tables (jet list, rarities), shared modules |

- `*.server.luau` = Script, `*.client.luau` = LocalScript, plain `*.luau` = ModuleScript.
- 3D models and VFX assets are made in Blender and committed under `assets/` (`.blend` source plus the exported `.fbx`/`.png`). Claude imports them into Studio.
- The track is built by code at server start (`src/server/Track/`, numbers in `src/shared/Config/Track.luau`), so every copy of the place gets the same track. New biomes go there too.

## Code style

- Luau with `--!strict` at the top of every file.
- Format with `stylua src`, lint with `selene src` before opening a PR.
- The server decides every roll result. The client only asks and shows. Never trust values sent from the client.
- All game numbers (rarity odds, prices, cooldowns) live in `src/shared/Config/`, not hardcoded in logic.
- Remotes are created in one place: `src/shared/Remotes.luau`.

## Testing

Run `rojo serve`, connect from the Rojo plugin in Studio, press Play. Only one person runs Rojo against the shared Team Create place at a time; otherwise test in your own local copy of the place.
