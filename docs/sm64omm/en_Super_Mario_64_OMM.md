# Super Mario 64 OMM

This is a fork of the Super Mario 64 EX world for a build that includes **Odyssey Mario's Moveset** (OMM).
It is the stock world, plus items for OMM's own moves and for capturing enemies.

## Where is the options page?

The player options page for this game contains all the options you need to configure and export a config file.
Player options page link: [SM64 OMM Player Options Page](../player-options).

## What does randomization do to this game?
Everything from the stock Super Mario 64 world applies: all 120 Stars, the 3 Cap Switches, the Basement and
Second Floor Key are location checks, and the optional move randomizer, entrance randomizer, ...

On top of that:

- **OMM Move Randomizer** locks Odyssey Mario's Moveset moves until you find the item: Spin Jump, Midair Spin, Roll,
  Cappy Throw, Cappy Bounce, Cappy Vault and Water Dash. (The spin pound is unlocked by the Ground Pound item and the wall slide by the Wall Kick item.)
- **Capture Randomizer** locks each enemy type (Goomba, Koopa, Bob-omb, ...) until you find its capture item.
  Variants of an enemy share an item (for example huge and tiny Goombas are covered by "Capture Goomba").

Apart from Sparkly Stars (below), none of these items are required to reach a location, with one exception: **every Bowser fight needs Cappy Throw and Capture Bob-omb**,
because OMM's Bowser is beaten by capturing a flaming Bob-omb, which starts with a Cappy throw. This covers the three regular
Bowsers and the two Sparkly Stars fights, and so every goal. If you do not randomize those two items, you have them from the start
and nothing is asked of them.

## Sparkly Stars
**WARNING: it is HEAVILY RECOMMENDED not to enable Sparkly Stars together with movement randomization** (Move Randomizer,
OMM Move Randomizer or Capture Randomizer). As a temporary measure, the logic requires **every randomized move and
capture** before any Sparkly Star, so they all come very late. Beating one without them breaks logic.

The **Sparkly Stars** option adds OMM's post-game challenge stars as checks: 30 per mode (Pink-Gold, then Crystal).
Each mode is unlocked by an item, which makes its blocks appear in Castle Grounds.

## What happens to the item pool?
OMM has no lives, so these items take the place of 1Up Mushrooms first. If there are not enough 1Up Mushrooms,
the total number of Power Stars is reduced to make room, and a warning is printed when the multiworld is generated.
Use `start_inventory_from_pool` to start with some of them.

## Sign-sanity
With **Sign-sanity** on, the first time you read each sign is a check: 91 new locations, on wooden signposts and on the
castle walls.

## Capture-sanity
With **Capture-sanity** on, the first time you capture each enemy type is a check: 40 new locations.
Yoshi has none and is never randomized, since the game only lets you capture Yoshi after every other capture. MIPS
stays in the basement until you have captured them. As a temporary measure, captures that cannot simply be walked to require every
randomized vanilla move in the logic.

## Blocks and coins
- **Blocksanity**: every breakable ! block is a check.
- **Permanent Coins**: collected coins stay collected (as see-through ghost coins that still heal), and the course counter
  carries over between visits. Capturing an enemy gives its coins.
- **Coinsanity**: a percentage of the individual coins are checks. They sparkle.

The coin catalog, coin rules and block table come from Spicy Mycena 64 by Alchav and contributors.

## Other features
- **Hue Shift**: each level gets its own colors (the HUD keeps its own).
- **Unlocked items screen**: press Z in the pause menu.
- **Traps**: some 1Up Mushrooms are replaced by traps (Black and White, Darkness, Upside-Down, Horizontal Flip,
  Rainbow, 1-Health, Lose Cappy, Runaway Coins). **Rainbow changes colors constantly**: if you have epilepsy or
  sensitive eyes, remove it from the Enabled Traps option.

## Toad
The Toad capture works like any other: you have it from the start, unless the Capture Randomizer includes it.
A captured Toad can walk through star doors, skipping their star requirement (key doors still stop him).