# Research files

- `history-check.md`: the 1598 voyage facts checked against sources.
- `gdd-corrections.md`: proposed changes to `docs/GDD.md`.
- `osm/`: OpenStreetMap extracts (Overpass API, 2026-12-01) used for coordinates. © OpenStreetMap contributors, ODbL.
- `scripts/`: scripts that write the data files and the review pack. From the repo root:

```
python -I docs/research/scripts/build_peaks.py docs/research/osm/peaks_waterfalls_caves.json data/peaks.json
python -I docs/research/scripts/build_landmarks.py docs/research/osm data/landmarks.json
python -I docs/research/scripts/build_species.py data/species.json
python -I docs/research/scripts/build_review.py .
```

The facts are typed into the scripts with their source links; edit a script and rerun it rather than hand-editing the JSON.
