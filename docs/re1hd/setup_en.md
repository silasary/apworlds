# Resident Evil HD Remaster Setup Guide

## Requirements

- Resident Evil / biohazard HD REMASTER on Steam for Windows (current Steam update). The client
  identifies the game build and refuses builds it does not know.
- [Archipelago](https://github.com/ArchipelagoMW/Archipelago/releases) 0.6.7 or newer.
- No other tools or mods are needed.

## Installation

1. Download `re1hd.apworld` from the releases page and place it in Archipelago's
   `custom_worlds` folder.
2. Copy `Resident Evil HD Remaster.yaml` into Archipelago's `Players` folder, set `name` and
   choose your options. Every option is described in the file; there is more about some of them in
   [Options in detail](#options-in-detail).
3. Generate and host the multiworld as usual.

## Playing

1. Start the game. Start a new game as Jill on Normal, or load a save from this seed.
2. Open the Archipelago Launcher, start **Resident Evil HD Remaster Client** and connect to the
   server.
3. Play. Picking up a randomised item sends its location; the game briefly shows the original
   item, which the client then removes.
4. Items received from the multiworld go to the item box (see `received_item_destination`). The
   Lock Pick and the Book of Curses (Sword Key) always go straight to Jill. Abilities, souls, maps and files
   need no space: they work as soon as you receive them.
5. The goal completes automatically: at the helicopter ending for `complete_game`, or on reaching
   the Garden Shed for `mansion_escape`. `/escaped` completes it manually if needed.

Keep the client running while you play. A pickup made while it is closed still counts when you
reconnect, but you keep the original item.

The client keeps a delivery record in the last item box slot (slot 256); leave that slot empty.
After loading an older save, the client re-sends exactly the items that save is missing.

### Recommended game settings

- For on-screen Archipelago messages, set the game to **windowed** mode and enable
  `borderless_fullscreen`; the game's own fullscreen hides other windows.

## Client window

- **Tracker** tab: the checks you can do now, by area and room.
- **Items** tab: the keys, story items, weapons, abilities, souls, maps and files you have, and how often Jill has died in this
  run. **Pop out** gives it a window of its own, and it can show at both sides of the game while the inventory is open.
- **Key Map** tab: every floor of the game. Doors are coloured by the key they need and shown
  red until you can open them; one-way doors are green. Jill's room is highlighted using her
  position in the game. Hover over a room or door for details. With `key_map_shortcuts`, buttons
  take Jill straight to any typewriter room you have already visited (the screen fades to black,
  then she is there). With `boss_rush`, each boss room shows its boss until that boss is dead.
- **The game's own map** uses the Key Map's door colours too: red means you can't open it yet, the key's colour means you have
  the key, and dark green is a one-way door. Other doors keep the game's colours. A key on the map names the colours of the floor you
  are looking at. With `tyrant_stalker`, a red skull shows where
  the Tyrant is (grey while he is down).

## Client commands

| Command | Description |
|---|---|
| `/status` | Game connection, delivered items and locations. |
| `/delivered` | Received items and whether each is in the game. |
| `/redeliver N` | Deliver received items again from number N. Normally not needed. |
| `/keys` | Received keys and progression items. |
| `/inlogic`, `/stuck` | Locations you can reach now. |
| `/box` | What has arrived in the item box since you last visited one. |
| `/itembox` | Open the item box (also F7 or the `item_box_button`). `/itembox key F1-F12\|off`, `/itembox mode off\|save_rooms\|anywhere`. |
| `/sortbox` | Sort the item box now. `/sortbox auto on\|off` toggles automatic sorting. |
| `/shortcut <room>` | Go to a typewriter room, e.g. `dining room` or `residence storeroom`. Repeat to cancel. |
| `/autosave` | Save to the autosave slot now (in a save room). |
| `/autoload on\|off` | After a death, load the autosave by itself (needs autosave). No word: show the setting. |
| `/bosses` | Boss Rush: which bosses are dead. |
| `/doorskip on\|off` | Skip door-opening animations. |
| `/borderless on\|off` | Borderless fullscreen. |
| `/overlay on\|off` | On-screen messages over the game. |
| `/tracker on\|off` | Show or hide the Tracker, Items and Key Map tabs. |
| `/gamemap on\|off` | Door colours and the stalker on the game's own map. |
| `/unstick` | If Jill is stuck after loading a save (fixed camera, no inventory). |
| `/testtrap <name>` | Try a trap on yourself; nothing is sent to anyone. |
| `/adopt` | Mark the loaded save as this seed's, if the client does not recognise it. |
| `/escaped` | Complete your goal manually. |
| `/research on\|off` | Show the commands used for finding bugs. Not needed to play. |

## Options in detail

- **Filler items** (what traps, special items and Stars Emblems replace): Handgun Magazine 25%, Green Herb 25%,
  Shotgun Shells 14%, First Aid Spray 9%, Red Herb 8%, Blue Herb 8%, Grenade Shells 4%, Magnum Rounds 3%, Acid Shells 2%,
  Incendiary Shells 2%.
- **`enemy_randomiser`:** ordinary enemies may become a Hunter, Cerberus, crow, Chimera, spider or Crimson Head. A room keeps
  the same enemies for the whole seed. Rooms with a boss or a story scene keep theirs. With `ungrouped_bosses`, about one room
  in three also gets a boss. These extra bosses can't block your way, need no soul and don't count for Boss Rush.
- **`tyrant_stalker`:** it roams the area you are in and changes room every 10 to 15 seconds. Firing a gun draws it towards you.
  If it finds you, it chases you until you are 3 or more rooms away. When you go to another area it follows about 30 seconds
  later. It never enters the Drug Room, East Wing Storeroom, Cabin, Residence Storeroom or Lab Item Box Room, and it is gone
  for good once you beat the real Tyrant. Knocking it down doesn't count for Boss Rush.
- **`main_hall_defence`:** works once the front door has had its Cerberus scene. Your game is saved first and your items are put
  away; you start with a Handgun, a knife, some ammo and 750 points. Hits and kills give points for the shop, which is the
  item box. Dying loads the save and sends no Death Link.
- **`random_puzzles`:** the Laboratory codes are in Mail to the Chief of Security, Crumpled Memo and Security Protocols; the dog
  statues in the Keeper's Diary. You receive these files as items.
- **`door_lock_randomisation`:** each key has as many uses as it has doors. Electronic doors, lifts, ladders, the game's own
  one-way doors and the doors of save rooms and boss rooms never change.
- **`boss_souls`:** Lisa Trevor's tomb and the Tyrant's laboratory stay shut until you have their soul. `boss_rush` needs all
  seven.
- **`random_start_room`:** the game begins in the Main Hall, and about ten seconds in the client moves Jill to the start room.
- **`autosave`:** the Ink Ribbons in the starting item box are swapped for a random item.
- **`game_resolution`:** a resolution higher than your monitor's is skipped.

## Troubleshooting

- **The client refuses the game build:** the game was updated or is a version the client does
  not know. Report it with the client log.
- **Nothing is in logic:** run `/inlogic`; if it lists nothing, report it with the client log and
  your seed.
- The client log is in Archipelago's `logs` folder.