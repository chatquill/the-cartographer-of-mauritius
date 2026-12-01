"""Fixed settings for the terrain pipeline. Change here, not in the scripts.

World frame (shared with game/terrain/geo_coords.gd, keep both in sync):
  * Projection: UTM zone 40S, EPSG:32740, metres.
  * World origin (0, 0, 0) = UTM easting ORIGIN_E, northing ORIGIN_N, sea level.
  * Godot X = easting - ORIGIN_E   (east is +X)
  * Godot Z = ORIGIN_N - northing  (north is -Z, Godot's "forward")
  * Godot Y = height above sea level in metres (Copernicus heights are EGM2008).
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent
REPO = ROOT.parent.parent
RAW = ROOT / "raw"          # downloads, gitignored
BUILD = ROOT / "build"      # full-island outputs, gitignored (regenerate with run.py)
GAME_TERRAIN = REPO / "game" / "terrain"

CRS_UTM = "EPSG:32740"
ORIGIN_E = 557000.0
ORIGIN_N = 7761000.0

VERTEX_SPACING = 4.0        # metres between height samples (DECISIONS.md)
REGION_SIZE = 1024          # Terrain3D vertices per region side. 1024 * 4 m = 4096 m.
REGION_METRES = REGION_SIZE * VERTEX_SPACING
# 512 would give 2048 m regions and a 65.5 km world, too small for the main
# island plus Round and Serpent islands (about 79 km north-south). 1024 gives 131 km.

# Lon/lat box that holds every island and islet, plus a sea margin.
BBOX_LONLAT = (57.25, -20.58, 57.85, -19.78)  # west, south, east, north

# Region index range (inclusive) covering BBOX_LONLAT in the world frame.
# region (rx, rz) spans X [rx*4096, (rx+1)*4096), Z [rz*4096, (rz+1)*4096)
REGION_X_RANGE = (-7, 6)
REGION_Z_RANGE = (-12, 8)

# A sea region is kept if any of its pixels is within this distance of land.
KEEP_SEA_WITHIN_M = 2500.0

# Copernicus GLO-30 tiles (public AWS bucket, no login).
DEM_TILES = ["S20_00_E057_00", "S21_00_E057_00"]
DEM_URL = ("https://copernicus-dem-30m.s3.amazonaws.com/"
           "Copernicus_DSM_COG_10_{t}_DEM/Copernicus_DSM_COG_10_{t}_DEM.tif")

OVERPASS_URL = "https://overpass-api.de/api/interpreter"
USER_AGENT = "cartographer-of-mauritius-terrain-pipeline/1.0"

# Simple sea floor until real bathymetry is added (follow-up: GEBCO + Allen Coral Atlas).
# depth(d) for sea pixels at distance d metres from the OSM coastline. NOT real data.
SEA_SHORE_DEPTH = 0.8       # depth right at the shore
SEA_LAGOON_DEPTH = 3.0      # reached at LAGOON_WIDTH
LAGOON_WIDTH = 1200.0
SEA_DEEP_DEPTH = 40.0       # reached at DEEP_AT
DEEP_AT = 4000.0
LAND_MIN_HEIGHT = 0.3       # land pixels never drop below this

# Grand Port slice: region indices (inclusive). Covers Lion Mountain,
# Grand Port bay, Mare aux Songes and Ile aux Aigrettes.
SLICE_GRAND_PORT = {"name": "grand_port", "rx": (3, 5), "rz": (2, 5)}

# Terrain3D texture ids, in the order textures are added to the asset list.
TEXTURES = [
    # (id, name, poly haven asset)
    (0, "sand", "coast_sand_01"),
    (1, "grass", "sparse_grass"),
    (2, "forest_floor", "forest_ground_04"),
    (3, "rock", "cliff_side"),
    (4, "mud", "brown_mud_leaves_01"),
    (5, "river_stones", "river_small_rocks"),
    (6, "leaf_litter", "forest_leaves_02"),
    (7, "laterite", "red_laterite_soil_stones"),
]
TEXTURE_RES = "2k"

MASK_NAMES = ["water", "beach", "cliff", "wetland", "river", "forest"]
