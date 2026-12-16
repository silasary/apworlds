# Changelog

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
  - Play as Hilbert or Hilda via skip_intro_gender (overworld, battle back sprite, and VS cutins)
  - randomise_back_sprite to randomise Nate/Rosa's battle back sprite per battle using Pokéstar Studios costumes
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