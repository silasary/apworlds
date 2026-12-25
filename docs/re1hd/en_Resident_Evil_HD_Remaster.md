# Resident Evil HD Remaster

## What does randomization do to this game?

Every item pickup in the game is shuffled across the multiworld: keys, quest items, weapons,
ammo, herbs and more, from the Mansion through the Courtyard, Residence, Caves and Altar to the
Laboratory. Maps, files and first visits to each room can also be locations; maps and files are then items as well.

There are options to shuffle the enemies, the guns' damage, clip, fire rate and reload speed, which guns exist, and the answers
to several puzzles (`random_puzzles`). The door lock randomiser changes which key opens which door.
Every seed is checked to be beatable.

## What is the goal?

By default, escape on the helicopter at the end of the game. The `mansion_escape` goal is a
shorter game that ends when you reach the Garden Shed.

**Boss Rush** (`boss_rush`): the Signal Rockets are locked behind seven bosses -
the Crypt Crimson Head, Plant 42, Yawn (Library), Black Tiger, Neptune, Lisa Trevor (Altar) and the
Lab Tyrant. When all seven are dead the rockets go straight into Jill's inventory. The client's Tracker tab and `/bosses`
show which are left, and the Key Map marks each boss room with a skull.

**The caves below Barry's lift:** the lift only goes down, so the Broken Flamethrower (which opens
Lisa's door, the only way out) is always found down there, and goes straight into Jill's inventory.

## Can I start somewhere other than the Main Hall?

**Random start room** (`random_start_room`): a new game begins in the Main Hall as
usual, and about ten seconds in the client moves Jill to a random save room - the Dining Room or the
East Wing Storeroom (`mansion_save_rooms`), or also the Mining Area, Cabin or Residence Storeroom
(`save_rooms`). The seed is only made with a start room it can be finished from. The intro plays
again the first time you walk back into the Main Hall, so Barry's Lock Pick check gives junk with
this option (the real Lock Pick is somewhere else in the seed).

## What else can be an item?

- **Abilities:** the Gun License (no guns without it), the Strength Upgrade (no pushing without it; a second one pushes faster), the
  Climbing Gear (no climbing without it) and First Aid Training (no combining herbs without it).
- **Boss souls:** a boss isn't there until you receive its soul.

Each has its own option and is off by default.

## Where do received items go?

Into the item box by default, so nothing is lost when Jill's inventory is full. The Lock Pick
and the Book of Curses (Sword Key) always go straight to Jill.

## Which characters and difficulties are supported?

Jill on Normal.