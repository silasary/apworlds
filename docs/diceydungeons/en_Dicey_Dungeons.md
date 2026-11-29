# Dicey Dungeons

## Where is the options page?

The [player options page for this game](../player-options) contains all the options you need to configure and export a
config file.

## What does randomization do to this game?

Your pool of items (equipment) which you can acquire throughout your runs has been turned into AP items, which are added back into your pool when you receive the item. NOTE: Items gained will only be added to the pool for future runs, not your current run.

## What characters are supported?

All characters (Warrior, Thief, Robot, Inventor, Witch, and the Sixth Character) are now supported by this mod.

The Finale is not yet supported though.

## What is the goal of Dicey Dungeons when randomized?

The game is Completed once you have beaten all 6 episodes for all of your selected Characters.

## What items and locations get shuffled?

All items in the item pool will get shuffled, and will only be re-added when the item is received. Locations will be (if configured) chests, shops, trades, and Level ups.

## Which items can be in another player's world?

Any of the items which can be shuffled may also be placed into another player's world.

## What does another world's item look like in Dicey Dungeons?

An item belonging to another world will show up as a Gray equipment box, featuring the item's name, its owner in the multiworld, and some flavor text about how important it (probably) is.
NOTE: Due to technical limitations, items do not get sent to the multiworld immediately. They are sent once any combat is started with the item equipped or in your backpack.

## When the player receives an item, what happens?

Your Client will report receiving the item, and the item will be added to future episode generation, but your current run will not be affected in any way.

## Why aren't my items appearing?

You may be wondering where your equipment is, if you've received some from the multiworld but keep getting filler in your chests / shops. All of the following prevent you from receiving real equipment:

1. You have not started a new Episode run since receiving that equipment. Runs generated when starting an episode are locked in with their items, so any new AP items you receive cannot load in until the next time you start a run.
1. You have remaining AP location checks for that spot. If you set checks_per_chest higher than 1, every chest will continue filling with AP location checks on future runs until you are out. The same goes for shops and trades.
1. You have not received enough equipment for a location to be populated. Equipment is filled in to applicable places, roughly, from the start of the episode on. So if you receive real equipment from a Floor 1 chest, but filler in Floor 2 chest, this is why.
1. The equipment you have received is not applicable in the locations you are checking. All equipment are locked to only be received in certain episodes, and certain types of locations (chests/shops/trades), based on their appearances in the base game. So if you receive filler from a Floor 1 chest, but your Floor 2 shop fills with a real piece of equipment, this is why. Or, if your Episode 1 is barren of equipment, but Episode 6 populates with some, this is why. The data can be viewed [here](../data/game_data.py)

## I can't launch the game "Game launcher error: Executable not found"

The setting for your Dicey Dungeons install folder is probably not correct. Check the path with client command `/install_folder`. 

If the folder is incorrect, please correct it in the "diceydungeons_options" section of your host.yaml file (in your Archipelago install), then restart the Client.

## I'm playing with "Upgrade equipment" set to "all equipment", why is some not upgraded?
1. If you're seeing a "LOCKED" item (requiring dice rolls to unlock) in a Shop and it is showing you the normal equipment instead of upgraded, this is a known issue, and likely due to base game code (will not be fixed).
1. In "Finders Keepers" episode for the Thief, and "Losers Weepers" for the Jester, stolen equipment is not upgraded. This is a known limitation, fix is not currently planned but may be completed someday.
1. For Jester, level up rewards which are not booster packs will not be upgraded. This also is a known limitation, fix is not currently planned.
1. If none of the above, it is probably a bug, feel free to report it to the discord!

## If I'm playing with "Use equipment from any character" enabled, what equipment should I exclude?
There is some equipment that is character-specific, that is best to avoid if not relevant, since they will not do anything in your run.
These items are listed below, grouped by the character that they are for (if not applicable to your run, I recommend excluding them):

### Robot
- Buster Sword
- Cheat Code
- Concatenate
- Cooling Fan
- Dragon's Tooth
- Fixed Payout
- Free Spin
- Heat Sink
- Increment
- Memory Leak
- Overclock
- Ruby Weapon
- Safe Bet
- Short Circuit
- Spud Cannon
- Stack Overflow
- Ultima Weapon
- Virus

### Inventor
- Encyclopedia
- Grindstone
- Screwdriver

### Witch
- Harvest Scythe
- Lunasa
- Spring Equinox

### Jester
- Call for Backup Inventor
- Call for Backup Inventor?
- Call for Backup Warrior
- Call for Backup Warrior?
- Call for Backup Witch
- Kapow


## Special Thanks
- krunk - For creation of the Archipelago logo featuring the characters from Dicey Dungeons, featured on the mod's title screen
- The creators of the Tennis Dungeons Mod Special - For their creativity and inspiration
  - not mario
  - Wibi
  - Dummy
  - Sefcear
  - Neypah_Tit
- The users of the dicecord Discord, especially those in the dicey-modding channel - for technical assistance (and inspiration)