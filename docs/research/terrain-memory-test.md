# Terrain memory test (full island, heights only, 4 m)

Run on 2026-12-01 by `tools/terrain/run.py memtest`. Numbers are measured, not estimated.

## Setup

- Machine: NVIDIA GeForce RTX 4060, 32 GB RAM, Windows-11-10.0.26300-SP0
- Godot 4.7.2, Terrain3D 1.1.0, Forward+ renderer, 1920x1080 window
- Vertex spacing 4 m, region size 1024 (4096 m)
- Regions: 190 kept (land, or sea within 2500 m of land) out of 294 in the bounding box
- Heights only were imported. Terrain3D still allocates a control map and a colour map for every region (1024 x 1024 x 4 bytes each, like the height map), so painting textures later does not add region memory; the texture arrays themselves add about 100-200 MB.

## Results

| Measure | Empty terrain | Full island | Island cost |
| --- | --- | --- | --- |
| Process RAM, peak (psutil RSS) | 574 MB | 3122 MB | 2548 MB |
| Godot static memory, after load | 61 MB | 2596 MB | 2534 MB |
| Video memory (Godot monitor) | 207 MB | 2747 MB | 2540 MB |
| Texture memory (Godot monitor) | 171 MB | 2705 MB | 2534 MB |
| Load time (set data_directory) | - | 5.0 s | |
| First two frames after load | 49 ms | 6 ms | |
| FPS, whole island in view (avg of 60 frames) | 135 | 144 | |
| Disk size of Terrain3D data | - | 611 MB | |
| Headless import time | - | 11 s | |

Loaded regions reported by Terrain3D: 190. Height range: -40.0 to 819.5 m.

## Verdict

**GO** for a single, always-loaded full island at 4 m.

Thresholds used: island cost under 4 GB RAM and 3 GB VRAM (so it fits a 16 GB / 6 GB GTX 1660-class PC with room for foliage and props), load under 30 s.

Not measured here: terrain textures, foliage, props, collision for the whole island, and the target GTX 1660 (6 GB) card. The island took 2.5 GB of VRAM here, leaving about 3.0 GB on that card for everything else. If that gets tight: Terrain3D 1.1 can compress the colour map, sea-only regions could be dropped further (keep distance is 2.5 km), and the far north islets could become separate small scenes.
