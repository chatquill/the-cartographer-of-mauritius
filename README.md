# The Cartographer of Mauritius

A no-combat exploration game. You map the real island of Mauritius at 1:1 scale as it was when the Dutch landed in 1598. The game ends when your map is complete.

Built with Godot 4.7.2 and the Terrain3D plugin. Personal project, PC only, English only.

- Design: [docs/GDD.md](docs/GDD.md)
- Decisions that override or complete the GDD: [docs/DECISIONS.md](docs/DECISIONS.md)
- Rules for AI agents working here: [CLAUDE.md](CLAUDE.md)

## Layout

| Path | What |
| --- | --- |
| `game/` | The Godot project (`project.godot` lives here) |
| `tools/terrain/` | Python pipeline: elevation + OpenStreetMap data to Terrain3D heightmaps and masks |
| `data/` | Source-checked game data: landmarks, peaks, rivers, species (JSON) |
| `docs/` | GDD, decisions, review pack |

## Data credits

Elevation: produced using Copernicus WorldDEM-30 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018, provided under COPERNICUS by the European Union and ESA; all rights reserved.
Map data © OpenStreetMap contributors (ODbL).
