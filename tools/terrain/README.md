# Terrain pipeline

Turns real elevation and OpenStreetMap data into Terrain3D terrain for Godot.

## Run it

From a clean checkout, in PowerShell at the repo root:

```powershell
powershell -ExecutionPolicy Bypass -File tools\terrain\run.ps1
```

That creates `tools/terrain/.venv`, installs `requirements.txt`, then runs `run.py`, which:

1. Downloads Copernicus GLO-30 tiles `S20_00_E057_00` and `S21_00_E057_00` from the public AWS bucket, OpenStreetMap features from the Overpass API, and six CC0 Poly Haven textures. All cached in `raw/` (gitignored).
2. Builds every 4096 m region of the island at 4 m spacing: resamples the DEM (cubic) to UTM 40S, cuts the coastline from OSM, adds a placeholder sea floor, and rasterises the masks.
3. Writes the full-island outputs to `build/` (gitignored) and the Grand Port slice outputs into `game/terrain/`.
4. Runs Godot headless to import the slice into Terrain3D (`game/terrain/data/grand_port/`) and to rebuild `game/terrain/grand_port.tscn`.

Takes about 3 minutes after the first download. Godot is found at the path in `run.py` or the `GODOT` environment variable (the `_console.exe`).

Other commands (pass them to `run.ps1` or `run.py`):

| Command | What |
| --- | --- |
| `--no-godot` | Python steps only |
| `memtest` | Imports the full island (heights only) into `game/terrain/data/_memtest_full/` (gitignored), measures it, writes `docs/research/terrain-memory-test.md` |

Tests: `.venv\Scripts\python -m pytest tests` (Python), and in Godot the GUT tests in `game/terrain/tests/`.

## Outputs

| File | What |
| --- | --- |
| `build/mauritius_height.r16` + `.json` | Full island heightmap, 14336 x 21504, R16 little-endian. Min/max height and world rectangle in the JSON |
| `build/grand_port_height.r16` + `.json` | Same for the slice, 3072 x 4096 |
| `build/masks/mauritius_<mask>.png` | Full island masks, 8-bit, same grid as the heightmap. 255 = inside |
| `game/terrain/masks/grand_port_<mask>.png` | Slice masks (committed) |
| `build/full/`, `build/grand_port/` | Per-region raw tiles (`.f32` heights, `.u32` control) and `manifest.json`, read by `game/terrain/tools/import_regions.gd` |
| `build/osm_peaks.json` | OSM peaks in world coordinates, for checking heights |
| `game/terrain/textures/` | Channel-packed textures (albedo+height, normal+roughness), sources in `credits.json` |

Masks: `water` (sea and inland water), `beach` (natural=beach/sand), `cliff` (natural=cliff, 6 m each side), `wetland`, `river` (waterway river 8 m, stream 2.5 m, canal 3 m each side), `forest` (natural=wood, landuse=forest: the modern forest, not 1598).

## World frame and coordinates

Everything uses one frame so landmarks from real coordinates land in the right place.

- Projection: UTM zone 40 south, EPSG:32740, metres, WGS84.
- World origin `(0, 0, 0)`: UTM easting 557000, northing 7761000, at sea level. That is about 20.24783° S, 57.54576° E, in the middle of the island.
- `x = easting - 557000` (east is +X)
- `z = 7761000 - northing` (north is -Z, Godot's forward)
- `y` = height above sea level in metres. Sea level is `y = 0`.

In GDScript:

```gdscript
var pos := GeoCoords.latlon_to_world(-20.38, 57.72)   # lat, lon in degrees -> Vector3, y = 0
var ll := GeoCoords.world_to_latlon(pos)               # [lat, lon] as PackedFloat64Array
var on_ground := $GrandPort.latlon_to_ground(-20.38, 57.72)  # y = terrain height (never below sea level)
var h := $GrandPort.get_height(pos.x, pos.z)           # terrain height, negative under the sea
```

`GeoCoords` (`game/terrain/geo_coords.gd`) implements the UTM projection itself (Krüger series), matching pyproj to under 1 cm across the island. Lat/lon come back as 64-bit arrays because Godot's `Vector2` is 32-bit.

In Python: `pyproj.Transformer.from_crs(4326, 32740, always_xy=True)`, then subtract the origin as above.

## Regions

- Vertex spacing 4 m, Terrain3D region size 1024, so one region is 4096 m square.
- Region `(rx, rz)` covers x from `rx*4096` to `(rx+1)*4096` and z from `rz*4096` to `(rz+1)*4096`.
- The island box is rx -7..6, rz -12..8. Only regions with land or sea within 2.5 km of land are kept.
- 512 regions (2048 m) would cap the world at 65.5 km, too small for the main island plus Round and Serpent islands (about 79 km north-south). 1024 gives 131 km.
- Grand Port slice: rx 3..5, rz 2..5, world x 12288..24576, z 8192..24576 (about 20.32° S to 20.47° S, 57.66° E to 57.78° E). It holds Lion Mountain, Grand Port bay, Mahébourg, Mare aux Songes, Île aux Aigrettes and Blue Bay.

## Texture painting (slice)

From `control.py`. Texture ids: 0 sand, 1 grass, 2 forest floor, 3 rock, 4 mud, 5 river stones.

- Land defaults to forest floor (the 1598 island was forested coast to summit).
- Slopes 18–30° blend to grass, 30–45° blend grass to rock, steeper is rock.
- OSM beach → sand, wetland → mud, rivers and streams → river stones, cliffs → rock.
- Sea floor → sand. Inland water → mud.

## Known limits (not verified, placeholders)

- **Sea floor is invented**: depth grows from 0.8 m at the shore to 3 m at 1.2 km, then to 40 m at 4 km. No reef, no real lagoon shape. Needs GEBCO and the Allen Coral Atlas.
- **Narrow summits are too low**: the 30 m DEM smooths spires. Measured against OSM `ele` tags: Lion Mountain 438 m vs 490 m, Pieter Both 735 m vs 820 m, Le Pouce 768 m vs 812 m. Broad peaks are close (Piton de la Petite Rivière Noire 816 m vs 828 m).
- **Copernicus is a surface model**: buildings and trees are included, so Mahébourg and forests are a few metres high.
- **Modern landscape is still there**: reservoirs, the airport platform at Plaine Magnien, road cuts. See follow-ups.
- Coastline comes from OSM; DEM pixels outside it are set to sea, inside it to at least 0.3 m.

## Follow-ups (not done)

1. 1598 corrections from the GDD: drain reservoirs (Mare aux Vacoas, Mare Longue, Midlands, La Ferme, Tamarind Falls), flatten the Plaine Magnien airport platform (partly inside the slice, south edge), remove the Port Louis reclamation, smooth towns (Port Louis, Curepipe, Mahébourg).
2. Peak correction: raise narrow summits to verified heights from `data/` with a smooth bump.
3. Real bathymetry and reef ring (GEBCO, Allen Coral Atlas, Sentinel-2).
4. Rivers as spline meshes along the OSM river lines; waterfalls.
5. Erosion/detail pass below 4 m if close-up ground looks too smooth.
6. Texture painting and colour map for the whole island; re-run the memory test after that.
7. Mangrove and marsh restoration at river mouths (the 1598 coast).

## Credits

Elevation: produced using Copernicus WorldDEM-30 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018, provided under COPERNICUS by the European Union and ESA; all rights reserved.
Map data © OpenStreetMap contributors, ODbL.
Textures: Poly Haven, CC0 (see `game/terrain/textures/credits.json`).
