# Xenoblade Chronicles - Overview

Archipelago randomizer for Xenoblade Chronicles (Wii) running with Dolphin Emulator.

See [Setup](setup_en.md) for instructions on setting up and playing the game.

## Randomization

 - Goal: Defeat Metal Face (~50%), Yaldabaoth (~80%), or Zanza (100%), configured by `goal`.
 - Areas (items): Unlocked progressively in story order, with all copies required to reach the goal. Bionis' Interior
   (Third Lung) is the path through Bionis' Interior after Satorl Marsh and unlocked with Makna Forest.
   - Access to locked areas is restricted by disabling affected story cutscene zones, exits/warps, environment
     interactions (e.g. buttons/teleporters), or NPCs (which turn invisible). Locations blocked by these restrictions
     are considered part of the next Area (e.g. Gold Face in Galahad Fortress requires Fallen Arm).
 - Arts & Manuals (items): Arts are unlocked in random order; individual Art/Manual ranks are unlocked progressively.
   - Arts: Monado and Break/Topple arts are progression. If `game_balancing` is `recommended`, characters start with 2
     arts, one damage (summon for Melia) and the other non-progressive (heal for Sharla), Shulk always starts with
     Monado Enchant, and Fiora's arts are located early in the multiworld (Sphere 1). Otherwise, characters start with
     only 1 non-progressive art and Shulk with a random Monado art.
   - Manuals: Once the art is learned, additional copies provide Intermediate/Advanced manual levels without requiring
     a manual to be read. Manuals can still be read and obtained in-game via purchase/drop.
 - Battles (locations): All unique story battles, including bosses and other required fights (e.g. Mechon).
 - Collectopaedia (locations): Collectopaedia page categories for Areas, i.e. excluding Other.
   - Rare Collectables (items): If `game_balancing` is `recommended`, areas where the Collectopaedia requires rare
     collectables (e.g. Ice Cabbage) have one accessible location containing a random rare collectable, prioritizing
     those required for categories with progression items.
 - Gems (items): Gems are unlocked in random order. If `game_balancing` is `recommended`, gem ranks are progressive (+1
   rank per copy) and also scale based on story progress (II/III initially, III/IV after Metal Face (Prison Island), and
   IV/V after Yaldabaoth (Agniratha)). Otherwise, gem ranks are random.
   - Quick Step: Max effect increased to 100% and gems received from Archipelago have their effect increased to
     15/30/50/75/100%. If `game_balancing` is `recommended`, one copy is located early in the multiworld (Sphere 1).
 - Landmarks (locations): All landmarks.
 - Unique Monsters (locations): All unique monsters, with logic for level scaling based on highest reachable boss.
 - AP/SP Bonuses (filler items): Additional AP/SP.

> **WARNING**: Areas with timed access will naturally have timed locations (e.g. Sword Valley). It is **STRONGLY
> RECOMMENDED** to keep an older save that can be reloaded for timed locations (e.g. before Mechonis Core). Missed
> locations can also be checked via the server's `send_location` admin command.