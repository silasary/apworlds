# Megabyte Punch

## What does randomization do to this game?

Access to the seven adventure levels is locked behind Progressive Level Access items. All 144 body parts are always shuffled into the
multiworld, with bit bundles as filler. Colorsanity is optional, shuffling in color unlocks and turning capsules into locations. 
Finding a part you have not received yet is a check. Once Archipelago sends you a part, it is in your collection, 
one copy lands in your inventory so you can swap it in mid-stage, and field pickups of it work
like in the normal game. The Cularjet Core is a mandatory starting item, because the tutorial needs it (picking it up in the
tutorial still sends its check).

## What counts as a check?

- Clearing each stage of a level and defeating each level's boss (27 checks, always on).
- **Colorsanity** (on by default): shuffles colors into the multiworld. Color Capsules become locations (30).
- Finding each of the 143 body parts (144 counting Cularjet Core) that drop in the adventure, win tournaments or sell in the shop.
  The shop only stocks parts whose check you have not sent yet: the cheapest of them from the stock your Level
  Access unlocks (2 more parts per Level Access, all of it with 6). Spots with nothing left to sell show "Sold out."
- **Tournament Wins** (0-25, default 1): every whole tournament you win (all 8 rounds in a row) is a check. Each
  tournament win also awards the next prize part you have not found yet (25 prizes in all; 5 of them are found
  nowhere else, and all 5 are among the first 14).
- **Chestsanity** (Off by default): Off = breaking a chest gives no check (the parts that part chests drop are
  still checks); Part Chests = the 61 golden part chests; All = all 299 chests (61 part chests and 238 bit chests).
- **Achievements** (off by default): 18 achievements (bosses, secrets, a tournament win, the Electro Caves
  speed run, kill and bit counts).
- **Hard Achievements** (off by default): 12 skill, grind and random achievements. They never hold progression.
  Either can be on without the other.
- **Achievement Item Pool** decides what can land behind achievements: Filler and Useful (default; no
  progression, no traps) or Any (hard achievements still never hold progression).

## Logic

	Level access is progressive, Cularjet Core is a starting item. Level 2 requires any Drill (Drill Arm, Drill Leg or Velox Chest)
	granting part as a prerequisite.
	
    Parts, Colors, and Chests within a level expect the corresponding number of level accesses. Tournament checks expect at least 3 level accesses.

**New Part Drop Boost** (off by default, but recommended): parts you have not sent the location check for become 10x more likely
to drop from part chests and random enemy drops. Heavily reduces grind.

## Traps, Overclocks and DeathLink

**Traps** (on by default) puts traps in the pool. Traps do not apply until you have control of your character in adventure.
**Trap Chance** (default 20%) turns that share of the Bit
- Damage
- Enemy
- Part Shuffle
- Gravity and 
- Reverse controls

**Overclock Chance** (default 3%, at most 20%) turns that share of the filler into **Overclocks**, a helpful filler
item granting you temporary strength: for 30 seconds your hits do 1.5x damage. Also does not apply until you have control of your character in adventure.

**Bits per Bundle** (default 50) is the size of each Bit Bundle.

**DeathLink**: with **Death Link Trigger** Game Over (default) losing your last life in the adventure, or with
Death every life you lose there, is shared with everyone else on DeathLink, and their deaths cost you a life while
you are in the adventure.

## What is the goal?

Set by the **Goal** option:

- Final Boss (default): defeat the Emperor at the end of Final Showdown (needs all 6 Level Access items).
- Tournament: finish **Tournament Wins** 8-round tournaments (Tournament Wins must be 1 or more). A loss ends a
  tournament run.
- Both: both goals