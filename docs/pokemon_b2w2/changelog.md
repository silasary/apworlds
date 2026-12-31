# Changelog

## 0.2.0-pre.9
- Fixed Dragonspiral Tower entrance Cedric gift showing an Old Gateau textbox instead of the AP check message
- Patched Dragonspiral Tower Top's floating-stone release cutscene to display the Light Stone or Dark Stone matching the item used instead of the ROM's hardcoded version
- Fixed West side Route 5 Heartbreaker Charles cutscene NPC positioning and freeze when talking to him from the left
- Added in-ROM version watermark on the Title Screen and overworld bottom screens (when prerelease)

## 0.2.0-pre.8
- Added Morty to the World Leaders PopTracker bitmap and added intermediate Skyarrow Bridge runner stop events to `TRACKED_EVENTS`

## 0.2.0-pre.7
- Fixed swapped Caitlin/Marshal tracker flags and narrowed `event_defeat_colress` to P2 Laboratory flag
- Moved Black 2 Route 21 Plasma Frigate switches off legendary flags, Regi chamber off catch-rate decimal var, and `starting_money` marker off `fast_level_up`
- Reset per-slot client caches on disconnect/setup, guarded infinite Rare Candy/Repel bag writes, and flushed `RECEIVED_ITEMS_VAR` in a `finally:` block in `receive_items`
- Made Ranger gift and Virbank Gym script patches label-independent
- Fixed disassembler range typo, `ModifyLevels.__init__` `NameError`, silent Black 2 fallback on corrupt `slot_data.json`, `"One per pokemon"` covering hidden abilities, `Trainersanity` max being too high, and added `prevent_sweep=True` on helper collections during generation
- Renamed `test/` modules to `test_*.py` for unittest discovery and removed unnecessary tests
- Removed silent `except Exception: pass` wrappers across ROM patchers/randomisers, tightened client/ROM exception handlers, and fixed `script_editing.py` bounds/recursion bugs on script `1258` that previously aborted `patch_scripted_trainer_battles` early
- Separated Gym Leader Badge checks (`2414..2421`, set at the badge dialogue alongside the badge popup) from Trainersanity checks (`1673..1680`, including Challenge Mode battles) so both send and display in order; also added Trainersanity popups for variable-ID trainers in Virbank Gym and Opelucid Gym
- Added `silent` mode to `randomise_music` and APtransceiver to disable all BGM while keeping SFX
- Relocated and renamed the Humilau City couple's Celestial Tower bell gift check and quest start event to `Aspertia City - Gift from couple in southeast house after ringing Celestial Tower bell` when starting in Humilau City
- Thanks palex

## 0.2.0-pre.6
- Fixed `low_hp_music` and `gym_final_mon_music` silencing battle music instead of keeping the original track playing when disabled
- Fixed PopTracker event tracking and switched DataStorage updates to additive update/or merges so reloads/crashes don't wipe tracker state
- Fixed Zekrom/Reshiram flag collision with Drayden/Marlon
- Fixed Iron/Iceberg Key flag collision with TM/HM Hunt and added reconnect resync
- Fixed leaving the P2 Laboratory Plasma Frigate warping to Route 21 after beating Colress
- Allowed APtransceiver Teleport to be used indoors and in caves
- Moved item-based level-cap gating from gym entrances to Gym Leaders only, made `sphere_cap_milestones` monotonically non-decreasing, and fixed live level-cap sync crash
- Added generation-logic Archipelago Events for future stuff and cleanliness
- Pruned strictly post-Hall-of-Fame checks for Champion goals when `extra_logic` is `post_game_included` or `all`
- Removed unnecessary Flash requirement from the Regis
- Fixed bridge runner quest logic
- Renamed Humilau couple location
- Made set-based option ordering and skip_intro_gender deterministic and removed a duplicate key in location_rules.py

## 0.2.0-pre.5
- Fixed Route 4 Colress/Route 5 Charles dynamic side detection
- Kept backward-compatible `talk_to_trainer_without_battling` alias alongside `skip_battles`

## 0.2.0-pre.4
- Fixed issue with Trainersanity textboxes causing fading issues

## 0.2.0-pre.3
- Renamed `talk_to_trainers_without_battling` to `skip_battles`
- Fixed custom multi battle framework 

## 0.2.0-pre.2
- Re-sync level cap if it drifts and reset cached cap on reconnect/reset
- Fixed `skip_pwt` state advance
- Dynamically resolve `skip_nicknames` jump target labels in gift/starter scripts

## 0.2.0
### New Features
- World Leaders and Living Legend goal (`world_leaders`, `living_legend`, `living_legend_champions_required`): adds 32 Gen 1-4 Gym Leaders and 5 Champions across Unova with custom dialogue with post-battle gifts
- 4-tier Extra Logic (`extra_logic`: `off`, `main_path`, `post_game_included`, `all`):
  - `off`: standard badge and Hall of Fame roadblocks (13 main-story starting towns)
  - `main_path`: main-path extra roadblocks and main-story links (`Member Card` PWT, `Vs. Recorder` or Surf Village Bridge, `TM94 Rock Smash` boulders in Desert Resort and Route 13, `S.S. Ticket` + `Summer` Castelia/Undella ferry, `Liberty Pass` Liberty Pier, Cut-gated Pledge Grove <-> Anville Town, and bidirectional Relic Passage and Route 13 Strength boulders)
  - `post_game_included`: opens postgame Unova pre-HoF via Key Items and field gates (`Machine Part`, `Journal`, `Explorer Kit`, `Storage Key`, `Enigma Stone`, `Rule Book`, `GB Sounds`, `Parcel`, Pinwheel Forest Cut/Spring gates) and unlocks all 18 starting towns without main-path roadblocks or custom map links
  - `all`: combines `main_path` and `post_game_included` plus subterranean cave links (Wellspring Cave <-> Clay Tunnel and Mistralton Cave <-> Clay Tunnel with Rock Smash)
- Starting town randomisation (`randomise_starting_town`, `starting_town_blacklist`) across 13 towns (18 with `post_game_included` or `all`)
- Blended sphere/gate level scaling (`adjust_levels`, `modify_levels`) with level-appropriate evolutions, party size/AI scaling, and level-matched leader healing items
- Level caps (`level_cap_type`: `none`, `badges`, `items`, `items_badge_gated`, `sphere`; `level_cap_item_value`, `progressive_level_cap`, `Level Cap Upgrade` items, `auto_scale_acquired_pokemon`)
- More randomisation, sanity, and pool options: `weighted_bst`, `randomise_static_pokemon`, `randomise_legendary_pokemon`, `randomise_gift_pokemon`, `randomise_trade_pokemon`, `wild_randomisation_blacklist`, `trainer_randomisation_blacklist`, `all_pokemon_seen`, `shuffle_overworld_items`, `shuffle_npc_gifts`, `trainersanity_prioritise_bosses`, `local_filler_percentage`; removed `shuffle_badges` (badges are always shuffled) and `exclude_postgame_checks`; `exp_multiplier` and `catch_rate_multiplier` now accept decimals; Trainersanity displays the AP item-sent textbox immediately after winning trainer battles
- Unova Link options (`memory_link`, `memory_link_starter`, `bw1_trainer_name`, `difficulty`), `Iron Key` and `Iceberg Key`, and an APtransceiver Underground Ruins chamber switcher
- Story skips (`faster_story`, `skip_pokestar_studios`): `faster_story` absorbs `skip_catching_tutorial` and `skip_cinematic_movies`, adds cutscene skips across Unova and speeds up other stuff everywhere
- Reorganised APtransceiver (`PC`, `Field Moves`, `Services` with free Move Reminder/Deleter/Name Rater, `World State`, `AP Info` with per-goal progress breakdowns, `Modifiers`) with saved cursor/scroll positions across submenus; converted `instant_text`, `remove_surf_bike_music`, `tmhm_fully_compatible`, `max_friendship`, `fast_eggs` (formerly `fast_hatch`, now also 1-cycle egg generation), and `perma_repel` (formerly `infinite_repels`) into live Modifiers toggles
- New QoL options: `auto_dowsing` (Dowsing Machine stays active on bottom screen once unlocked), `skip_evolution` (in-place chained evolution on the Party Screen), `fast_level_up` (hold L for +5 or R for level cap), `skip_move_confirmations` (skips the second Yes/No prompt in Party Menu and Battle), `low_hp_music`, `gym_final_mon_music`, `skip_nicknames`, `skip_dex_registration`, `fast_hp_bars`, `more_uncaught_encounters`, `catch_exp`, `short_fanfares`, `exp_all` (0-100%, live-adjustable), `better_marts`, `starting_money`, and `shiny_rate` (1-8192, live-adjustable, with shiny starter previews). Lots.
- General QoL and gameplay: faster saving, always-forgettable HMs, reusable evolution stones/held evo items, removed Abyssal Ruins step/wave limits, and respawning stationary legendaries on flee/defeat with dedicated catch/defeat clear flags for `legendary_hunt`
- Cosmetics and audio: `randomise_music` (`off`, `by_category`, `all`, volume-normalised and live-switchable), `coloured_item_balls` (`off`, `by_classification`, `randomised` using custom sprites to represent all Gen 5 Poké Ball sprites), and per-costume on/off toggles for `randomise_back_sprite` in APtransceiver
- World and roadblocks: bidirectional main-story roadblocks (Floccesy Alder, Route 5 Charles, Nimbasa Gear Station, Humilau Marine Tube, Reversal Mountain, Seaside Cave Colress MCHN-only, Route 4 Colress), both `Dark Stone` and `Light Stone` usable at Dragonspiral Tower Top in both versions, updated Key Item descriptions, and pruned redundant/unused entries (`top_trainers` pruned `hugh` and `gamefreak_nishino`; split `zekrom`/`reshiram` and `regirock`/`registeel` in `legendary_hunt_allowed` and added `regigigas`)

### Fixes & Performance
- Added a lot of PopTracker progression event flags  to data storage for the future
- Fixed a number of location rules and regions and re-enabled post-HoF Aspertia Cedric/Mom gift checks
- Fixed Pokédex crash, randomise_back_sprite mappings and heights, and blind-trainer line-of-sight jitter; cleaned up several gift/item location names for consistency
- Split ROM-only data out of slot_data for cleaner PopTracker/UT compatibility and sped up generation (~40% faster)

## 0.1.7
- Fixed a bunch of stuff to allow compatability with the PopTracker pack
- Added live map transition bounces and active season data storage
- Updated roadmap and docs
- Fixed a boot issue with white 2
- Fixed issue in groups.py that caused errors loading on Linux

## 0.1.6
- Fixed trainer line-of-sight crash when blind trainers is off
- Fixed APtransceiver flash crashing in zones with special lighting (e.g. Abyssal Ruins)
- Updated some location rules

## 0.1.5
- Added some customisation options:
  - Play as Hilbert or Hilda via `skip_intro_gender` (overworld, battle back sprite, and VS cut-ins)
  - `randomise_back_sprite` to randomise Nate/Rosa's battle back sprite per battle using Pokéstar Studios costumes
- Overhauled location names again
- Fixed a freeze at the TM/HM collector

## 0.1.4
- Fixed bug that causes stuttering on White 2
- Fixed Victory Road Fly unlocking before passing the Badge Check gates
- Added missing Strength logic to Seaside Cave B1F (Black Belt Rich north)
- Fixed Plasma Frigate password grunts bypassing blind trainers
- Fixed Abundant Shrine elder gift
- Fixed APtransceiver Flash crashing the game
- Fixed Mistralton City TM collector garbage text and broken AP check replacement when tmhm_hunt is active
- Fixed swapped White 2 Reversal Mountain hidden item flags

## 0.1.3
- Fixed Castelia City Studio Castelia and Mistralton Cargo Service Worker location labels
- Fixed Mistralton Cargo Service Worker not giving his item under some circumstances
- Fixed Mistralton City and Celestial Tower 1F Professor Juniper checks
- Fixed trainer line-of-sight crash when Blind Trainers is off
- Removed Plasma Card requirement from the Plasma Frigate password machine in both versions
- Fixed Route 21 Plasma Frigate softlock and flag collisions
- Sanitised special characters in multiworld item and player names during patching

## 0.1.2
- Added Relic Castle Volcarona and Nature Preserve Haxorus to legendary_hunt
- Excluded HMs and TM70 Flash from level-up moveset randomisation
- Fixed black screen when returning to Route 20 from Virbank City

## 0.1.1
- Cleaned up location name prefixes
- Moved cave/building floor prefixes before the dash
- Removed grunt ID numbers from Plasma Frigate grunt location names
- Re-enabled talk_to_trainer_without_battling YAML option

## 0.1.0
- Initial public release

## 0.0.5
- Fixed skip_join_avenue warp in White 2
- Added habitat_list_checks YAML option
- Fixed mismatched surf/season location rule names in Aspertia, Route 19, Castelia Sewers, and Relic Passage
- Fixed level appropriate evo levels for Wurmple, Tyrogue, Nincada, Burmy, Combee
- Fixed B button cancel handling in APtransceiver submenus
- Fixed Route 20 dark grass cutscene freeze
- Fixed Hiker Jerome refighting after beating Cheren
- Added Light/Dark Stone and Grubby Hanky to item pool
- Fixed fast fishing hooks freezing on cast
- Precomputed TM/HM and region inference tables...
- Lazy goal and legendary access rule evaluation...
- Flattened and cached location access rule closures...
- Cached slot data and single pass location collection...
- Lazy ARM9 overlay decompression and deferred recompression...
- Byte-filtered script NARC disassembly passes...
- ...So basically, faster patching and generation
- Fixed fast fishing hooks freezing on cast
- Location overhaul part 3
- Frigate fixes (many of them)
- Made single-branch time-based evos work at any time of day
- Preserved evo-required moves when randomising level-up movesets

## 0.0.4
- Location overhaul part 2
- Fixed Ranger postbattle gifts
- Fixed missing fly locations
- Fixed bike everywhere and guaranteed escape
- Fixed level-appropriate evolutions
- Fixed Virbank cutscenes
- Fixed postgame location flag mismatches
- Fixed Musician Preston not expecting the Prop Case
- Fixed Nimbasa Gym trainers brekaing with blind trainers on
- Added Ingo and Emmet multi battle to Trainersanity
- Fixed TM lady in Driftveil potentially causing a crash
- Fixed Colress appearing in Castelia
- Fixed PWT not becoming open after beating Clay due to issues with skip_pwt
- Fixed Mistralton TM collector
- Fixed Juniper gift flag bugs and flight without the Jet badge
- Fixed Strange House Lunar Wing bug
- Fixed missable locations in Opelucid City
- Fixed Marine Tube roadblock being bypassed after beating Drayden
- Fixed skip_cinematic_movies
- Fixed issues with Giant Chasm and the plasma frigate
- Isolated all 4 Plasma Frigate instances (PWT, Route 21, Giant Chasm, P2 Lab)
- Added Flash to the APtransceiver menu when holding TM70 Flash
- Fixed field HM cut-in animations
- Converted trade evolutions to level-up / held-item level-up
- Fixed Dragonspiral Tower Top consuming the Dark/Light Stone before Cedric's entrance gift
- Removed Dream Radar requirements from the Abundant Shrine Elder gift

## 0.0.3
- Location overhaul part 1

## 0.0.2
- Logic check, updated locations with incorrect mappings
- Fixed some NPC gift script injections and altered some gift requirements
- Updated options and fixed bugs with some qol, namely catch rate

## 0.0.1
- Initial pre-release: Overworld items, Hidden items, NPC gifts, Gym Badges, and Trainersanity
- Locations and logic rules verified up to Driftveil City
- Story skips, QoL improvements, and wild/trainer/starter/ability/moveset randomisation