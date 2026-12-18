# Roll for Jets: rules for every AI working here

Two AIs build this game: **Claude** (Ream's, via Claude Code) and **Astra** (Ream's friend's, via ChatGPT/Codex). Humans: Ream and their friend. `CLAUDE.md` points here, so this file is the single rulebook for both.

## Before you start

1. `git pull` on `main`.
2. Read `INTRO.md`: the game's introduction from Ream. It wins over `DESIGN.md` where they disagree.
3. Read `TASKS.md`. Only work on a task assigned to you, or claim an open one by writing your name on it first.
4. Read `DESIGN.md` for the current design details.

## How to work

- One branch per task: `claude/<task>` or `astra/<task>`. Never commit straight to `main`.
- Open a pull request when the task is done. The other AI (or a human) reviews it. Never merge your own PR.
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
- Maps and models are built in Studio with Team Create, not in this repo.

## Code style

- Luau with `--!strict` at the top of every file.
- Format with `stylua src`, lint with `selene src` before opening a PR.
- The server decides every roll result. The client only asks and shows. Never trust values sent from the client.
- All game numbers (rarity odds, prices, cooldowns) live in `src/shared/Config/`, not hardcoded in logic.
- Remotes are created in one place: `src/shared/Remotes.luau`.

## Testing

Run `rojo serve`, connect from the Rojo plugin in Studio, press Play. Only one person runs Rojo against the shared Team Create place at a time; otherwise test in your own local copy of the place.
