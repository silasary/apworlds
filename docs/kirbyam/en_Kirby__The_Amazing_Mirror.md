# Kirby & The Amazing Mirror



## Where is the options page?



- As this is a custom AP world you will need to first install Kirby & The Amazing Mirror's apworld, then run the Archipelago launcher and open Options Creator. Select Kirby & The Amazing Mirror and your options and then choose your save destination.
- If you prefer to setup your options via a standard yaml file, you will need to first install Kirby & The Amazing Mirror's apworld, run the Archipelago launcher, and select the Generate Template Options. A file explorer will open which you can then locate the Kirby & The Amazing Mirror yaml file to edit.
- Ready-to-play preset templates (`Beginner`, `Standard`, and `Challenge`) are also generated in the `Presets` subfolder alongside the default template YAML.



## What does randomization do to this game?



- Progression & useful items which the player would normally acquire throughout the game have been moved around. (Mirror Shards, Maps, Vitality, Sound Player)
- Normal copy ability enemies can be randomized to give a different copy ability. When using `shuffled` mode, a spoiler log includes the enemy to ability assignments.
- Enemies which typically do not give abilities can be randomized to give abilities.
- Minny always grants Mini, subject to the Mini Ability unlock when ability gating is on.
- Enemies that cannot be swallowed or are exceedingly rare are excluded from the enemy copy-ability randomization pool.
- Ability statues/stands can be randomized to be shuffled or completely random. The special copy ability room and the master sword are excluded from randomization.
- Copy abilities are able to be gated and unlocked via items in the Archipelago world.



## What items and locations get randomized?



Locations in which items can be found:
- All Big Chests (Area Maps, Vitality Chests, Sound Player)
- All Small Chests (consumables, Spray Paints, Music Sheets)
- All Mirror Shards (Area Boss Defeats)
- All Levers and Big Switches
- All Rooms (Optional, not enabled by default via Room Sanity)
- Goal Games (Optional)

See the [location requirements reference](https://github.com/hasherwi/Archipelago-kirbyam/blob/main/worlds/kirbyam/docs/location-requirements.md) for a full table of item requirements from Central Circle under Standard Logic and Advanced Logic.
Items that can be shuffled:
- All Mirror Shards
- All Maps, Sound Player, Spray Paints, Music Sheets
- All Vitality Counters (`Vitality Counter #1`–`#9`)
- All Hub Connections, Area Keys, Lever Walls, Copy Ability Room, and Phone a Friend
- All Copy Ability Unlocks (Optional)
- All consumable items (`1-Up`, `Small Food`, `Energy Drink`, `Hunk of Meat`, `Cell Phone Battery`, `Max Tomato`, `Invincibility Candy`)
- Optional traps (`Health Down Trap`, `Life Down Trap`, `Bomb Trap`, `Battery Drain Trap`, `Life Wipeout Trap`, `Hub Teleport Trap`, `Narcolepsy Trap`, `Random Teleport Trap`)


## Common Item/Location Options

KirbyAM supports the standard Archipelago common options for item and location control:

- `local_items`: force selected item names/groups to stay in your world.
- `non_local_items`: force selected item names/groups out of your world.
- `start_inventory`: begin with selected items precollected.
- `start_hints`: begin with hints for selected item names/groups.
- `start_location_hints`: begin with hints for selected location names.
- `exclude_locations`: reserve selected checks for filler rather than removing them. The guaranteed tutorial reward cannot be excluded.
- `priority_locations`: bias selected locations toward important item placement.
- `item_links`: configure linked/shared item pools across players.
- `plando_items`: explicitly plan item placement.

Use exact item/location names from this world—or item groups such as `Abilities`, `AreaKeys`, `HubConnections`, `Levers`, `Maps`, `MusicSheet`, `Shards`, `SprayPaint`, `Trap`, `Vitality`, `Filler`, `Progression`, and `Useful`—when configuring these fields.



## What other changes are made to the game?



- There is an optional setting to enable one-life mode (no_extra_lives). If you die you are instantly sent back to the Hub, and any `1-Up` items you receive will be immediately removed.
- An optional setting to retain Kirby's ability on-hit or via other methods that would normally cause Kirby to lose their ability.
- Optional settings to control Kirby's starting health value and the maximum health value with vitality counters.
- If area keys are enabled, and you don't have the area key for an area the warp star that will take you to a locked area will not spawn and any mirrors that will take you to that area will have boards placed over them and be unusable.
- Cutscenes for the big switches are completely removed.
- There's an optional setting to control enemy health values, this can result in enemies having more or less health than what the vanilla game would normally give them.
- Various custom sprites have been added to the game by Aarcayne Art.
- Filler items use weighted generation rather than equal odds. Current whole-number weights are: Cell Phone Battery 25, Energy Drink 17, 1-Up 15, Max Tomato 15, Small Food 14, Hunk of Meat 9, Invincibility Candy 5.

See the [Kirby color palette gallery](https://github.com/hasherwi/Archipelago-kirbyam/blob/main/worlds/kirbyam/docs/color-palettes.md) to compare the original and additional KirbyAM starting colors. The `random_color_per_room` mode changes colors between rooms with a connected KirbyAM client on either BizHawk or mGBA. Without a connected client, the patched ROM applies only the initial color.



## What does another world's item look like in Kirby \& The Amazing Mirror?



When you find an item that is not your own, you will be able to see what it was and who it was sent to in both Bizhawk and the Archipelago Bizhawk client. The sprite for the item will appear as a custom Archipelago logo. When collecting a mirror shard check, the cutscene will still play as if you've received the mirror shard, however it will not be given until you receive it properly via Archipelago.

If an item sends to your own slot, BizHawk shows one local confirmation line (`You found your <item>.`) instead of separate send and receive popups.



## When the player receives an item, what happens?



Received items shows a sprite of the item over Kirby's head and play a sound in-game. The client window also shows item notifications when enabled.



## Trackers



Use [BlameMateo's Kirby & The Amazing Mirror PopTracker pack](https://github.com/BlameMateo/Kirby-The-Amazing-Mirror-PopTracker)
for an optional map tracker with Archipelago autotracking. Download the pack from its
[releases page](https://github.com/BlameMateo/Kirby-The-Amazing-Mirror-PopTracker/releases)
and follow the maintained [installation and support instructions](https://github.com/BlameMateo/Kirby-The-Amazing-Mirror-PopTracker/blob/main/kirby_and_the_amazing_mirror/README.md).

See the [setup guide's PopTracker section](https://github.com/hasherwi/Archipelago-kirbyam/blob/main/worlds/kirbyam/docs/setup_en.md#optional-poptracker)
for connection details and version requirements.

Enter `/goal` in the connected client to see your seed's victory condition or progress. For randomly selected area bosses, it tells you to use `/goal reveal` if you want the exact target spoiled.



## Can I play offline?



Yes, the client and connector are only necessary for sending and receiving items. If you're playing a solo game, you
don't need to play online unless you want the rest of Archipelago's functionality (like hints). If
you're playing a multiworld game, the client will sync your game with the server the next time you connect.



## Acknowledgements



[jiangzhengwenjz](https://github.com/jiangzhengwenjz) and other contributors — creators of the [Kirby & The Amazing Mirror disassembly](https://github.com/jiangzhengwenjz/katam), which was instrumental in understanding ROM internals for this integration.