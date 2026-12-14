# Xenoblade Chronicles - Overview

Archipelago randomizer for Xenoblade Chronicles (Wii) running with Dolphin Emulator.

See [Setup](setup_en.md) for instructions on setting up and playing the game.

## Randomization

 - Goal: Defeat Zanza.
 - Areas (items): Unlocked progressively in story order, with all Area items required to reach Zanza.
   - Access to locked areas is restricted by disabling affected story cutscene zones, exits/warps, environment
     interactions (e.g. buttons/teleporters), or NPCs (which turn invisible). Locations blocked by these restrictions
     are considered part of the next Area (e.g. Gold Face in Galahad Fortress requires Fallen Arm).
 - Arts & Manuals (items): Arts are unlocked in random order; individual Art/Manual ranks are unlocked progressively.
   - Arts: Monado and Break/Topple arts are progression. All characters start with two random non-progression arts, and
     Shulk starts with Monado Enchant.
   - Manuals: Once the art is learned, additional copies give Intermediate/Advanced manuals (must be read).
 - Bosses (locations): All bosses, as well as other notable story battles (e.g. Mechon M82 Break/Topple tutorial).
   - Defeating a boss is currently determined based on story progress, which may delay location checks. This is most
     notable for Dragon King Alcar as the next story progress is the final teleporter, thus requiring Memory Space.
 - Landmarks (locations): All landmarks.
 - Unique Monsters (locations): All unique monsters, with logic for level scaling based on highest reachable boss.
 - AP/SP Bonuses (filler items): Additional AP/SP.

> **WARNING**: Areas with timed access will naturally have timed locations (e.g. Sword Valley). It is **STRONGLY
> RECOMMENDED** to keep an older save that can be reloaded for timed locations (e.g. before Mechonis Core). Missed
> locations can also be checked via the server's `send_location` admin command.