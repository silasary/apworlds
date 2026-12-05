# Room shuffle

Shuffles the rooms inside palaces, towns and caves.

```yaml
ZALiA:
  room_shuffle_type: across_dungeons
  room_shuffle_areas: [palaces, great_palace, towns]
  room_shuffle_own_pool: [towns]
  room_shuffle_percent: 50
```

| Option | Values (default first) |
|---|---|
| `room_shuffle_type` | `off`, `within_dungeon` (each palace on its own), `across_dungeons` (palaces share rooms), `global` (all chosen areas can mix) |
| `room_shuffle_areas` | Which rooms move: `palaces`, `great_palace`, `dragmire` (Quest 2), `towns`, `caves`, `death_mountain`, `maze_island`. Default: the three palace kinds |
| `room_shuffle_own_pool` | Areas that only swap among themselves, even with `global`: `palaces`, `towns`, `caves`, `death_mountain`, `maze_island`. Default: none |
| `room_shuffle_percent` | Percentage of eligible rooms that get shuffled (0-100) |
| `room_shuffle_layout_mode` | `compatible` swaps rooms only with rooms that have the same doors. `unrestricted` rebuilds the connections freely, so room shapes can differ |
| `room_shuffle_connections` | `matching` links left to right, up to down, door to door. `chaos` allows any side, like right to right. A door can also lead into a pit that drops you back where you came from |
| `room_shuffle_non_dungeon_type` | `within_region`. Without `global`, `across_regions` lets towns or cave areas share rooms |
| `room_shuffle_keep_entrances` | `true` keeps rooms that open onto the overworld in place |
| `room_shuffle_excluded_regions` | Regions to keep fixed: `WestA`, `EastA`, `DthMt`, `MazIs`, `TownA`, `TownB`, `PalcA` to `PalcH` |
| `room_shuffle_excluded_rooms` | Rooms to keep fixed, like `PalcA_03` |

## Always fixed

- Boss rooms, unless `randomize_dungeon_boss: true` (then the six crystal bosses swap rooms,
  and each crystal and boss check follows its fight)
- Great Palace bosses, the Ganon sequence, the start and ending screens
- Quest 2 rooms in Quest 1

## Good to know

- Small keys count for the palace a room now sits in
- `global` only mixes rooms that fit together, not any room with any other
- Overworld check counters count what you can reach through that entrance
- Town and palace *location* shuffle are separate options and work alongside

## Examples

- Each palace separately: `room_shuffle_type: within_dungeon`
- Everything together: `room_shuffle_type: global` and every area in `room_shuffle_areas`
- Towns only: `room_shuffle_type: global`, `room_shuffle_areas: [towns]`
- Everything, but palace rooms only swap with palace rooms, town rooms with town rooms and cave rooms with cave rooms: also set `room_shuffle_own_pool: [palaces, towns, caves]`
- Keep Midoro fixed: `room_shuffle_excluded_regions: [PalcB]`

## Developers

After editing rules in the room viewer, run `python tools/export_ap_room_logic.py --install`  
in the game project and rebuild the apworld.  
After extractor changes, run`python tools/build_room_logic_map.py --refresh-metadata` first and restart the viewer.