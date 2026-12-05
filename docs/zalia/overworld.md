# Overworld

Choose the map with `randomize_overworld`:

| Value | Map |
|---|---|
| `vanilla` | The original map. Default. |
| `native` | New terrain inside the original continent borders. |
| `procedural` | Two brand-new continents. |

## Procedural

```yaml
ZALiA:
  randomize_overworld: procedural
  entrance_shuffle: caves
  entrance_shuffle_preserve_gates: true
  randomize_town_locations: true
  randomize_dungeon_locations: true
```

| Option | Values |
|---|---|
| `death_mountain_layout` | `vanilla` keeps Death Mountain as is. `scattered` spreads its caves over West Hyrule, `worldwide` over both continents. |
| `maze_island_layout` | Same as above for Maze Island and East Hyrule. |
| `entrance_shuffle` | `vanilla` keeps destinations. `death_mountain` shuffles Death Mountain caves. `caves` shuffles all caves. `all` also mixes in towns and palaces. |
| `entrance_shuffle_preserve_gates` | Keep each destination in its walking area, so shuffled entrances never skip an item gate. |
| `overworld_climate` | `classic` mixes terrain, `chaos` scatters it, `wetlands` favors swamp and forest, `scrubland` favors desert, grass and graves. |
| `overworld_opening` | Checks reachable before any items: `tight` (8 or fewer), `normal`, `wide` (12 or more). A target, not a guarantee. |
| `overworld_encounter_scaling` | West areas behind Hammer, Flute or Boots use the tougher East encounters. |

## Native

```yaml
ZALiA:
  randomize_overworld: native
  overworld_west_style: terrain_shuffle
  overworld_east_style: terrain_shuffle
  overworld_death_mountain_style: terrain_shuffle
  overworld_maze_island_style: cave_shuffle
```

Each `overworld_*_style` option sets one area:

| Value | Effect |
|---|---|
| `vanilla` | Original terrain and entrances. |
| `cave_shuffle` | Original terrain, caves swap places inside their area. |
| `terrain_shuffle` | Also new terrain and walking routes. Default. |

`overworld_climate` sets the terrain mix of the new patches. Coastlines, water crossings,
scripted gates and item requirements stay vanilla. Native maps use the classic overworld art.

## Cave shuffle on vanilla and native maps

`entrance_shuffle: caves` (or `all`) swaps dead-end caves and secret tiles between regions.
Their checks follow them into the new region's logic.

- Spots reached by Boots, Raft or Hammer, and Kakusu sites, stay put.
- Caves you walk through stay put. `death_mountain` has no effect here.
- Towns and palaces use `randomize_town_locations` and `randomize_dungeon_locations`.
- The classic overworld art is used.

## Tips

- All modes work with room shuffle, boss shuffle and town or palace location shuffle.
- With any entrance shuffle, `disable_town_tunnels: true` stops town tunnels from skipping gates.

## Developers

Refresh the map data: in the game project, export the AP room catalog, run `python tools/export_ap_overworld.py`,
copy `build/overworld_stage/overworld.json` to `data/overworld.json` and rebuild the apworld.
Check with `python tools/check_random_overworld.py` and the `TestOverworld` tests.