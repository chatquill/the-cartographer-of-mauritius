# The Cartographer of Mauritius — agent rules

Read `docs/GDD.md` and `docs/DECISIONS.md` before working. DECISIONS wins over the GDD.

## Ownership (several sessions share this checkout)

Only edit files in your own area. Never run `git add -A`; stage your own paths only. Pull with rebase before pushing to `main`.

| Area | Paths |
| --- | --- |
| Terrain pipeline | `tools/terrain/`, `game/terrain/` |
| Gameplay | `game/` except `game/terrain/` and `game/data/` |
| Data and research | `data/`, `docs/REVIEW_PACK.md`, `docs/research/` |

`game/project.godot` belongs to Gameplay. Others ask for a change by noting it in their final report.

## Rules

- Godot 4.7.2 at `C:\Program Files\Godot_v4.7.2-stable_win64.exe` (check whether that is the exe or a folder holding it). GDScript only.
- The owner is not a programmer. Decide technical questions yourself; ask only about things that change what the player sees or need them to install or download something. Give install steps as plain numbered instructions.
- No paid assets, no accounts, no logins. If a download needs a login, stop and report the exact steps for the owner.
- Large binaries go through git-lfs (see `.gitattributes`). Raw downloaded geodata stays out of git (`tools/terrain/raw/`).
- Facts about Mauritius (heights, names, species, history) must carry a source URL in the data file. Mark anything unverified as `"verified": false`; never guess.
- Game logic is test-first with GUT. Report test results honestly, including failures.
- Conventional commits (`feat:`, `fix:`, `docs:`, `chore:`, `test:`).
- Use the cheapest model that does the job for sub-agents; keep reports short.
