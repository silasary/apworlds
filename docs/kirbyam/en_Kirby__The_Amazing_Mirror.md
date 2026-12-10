\# Kirby \& The Amazing Mirror



## Where is the options page?



- As this is a custom AP world you will need to first install Kirby & The Amazing Mirror's apworld, then run the Archipelago launcher and open Options Creator. Select Kirby & The Amazing Mirror and your options and then choose your save destination.
- If you prefer to setup your options via a standard yaml file, you will need to first install Kirby & The Amazing Mirror's apworld, run the Archipelago launcher, and select the Generate Template Options. A file explorer will open which you can then locate the Kirby & The Amazing Mirror yaml file to edit.



## What does randomization do to this game?



- Progression & useful items which the player would normally acquire throughout the game have been moved around. (Mirror Shards, Maps, Vitality, Sound Player)
- Normal copy ability enemies can be randomized to give a different copy ability. When using `shuffled` mode, a spoiler log includes the enemy to ability assignments.
- Enemies which typically do not give abilities can be randomized to give abilities.
- Minny always grants Mini, subject to the Mini Ability unlock when ability gating is on. The Minny-specific randomization option has been removed; other enemy randomization settings are unchanged.
- Enemies that cannot be swallowed are excluded from the enemy copy-ability randomization pool.
- The chance for an enemy to not have a copy ability can be controlled via the `ability_randomization_no_ability_weight`
- Ability statues (sometimes called ability trophies or ability stands) have a dedicated boolean toggle (`ability_randomization_statues`). With the toggle off, statues retain their vanilla abilities. In `shuffled` mode, each statue keeps one seed-deterministic assignment, which appears in the spoiler log. In `completely_random` mode, a regular statue makes a fresh draw every time its grant is triggered; independent draws may still repeat by chance. Statue draws use the configured ability whitelist, exclude Mini from the regular-statue pool, and remove gated abilities until their AP unlock items are received. Statues always draw an ability when at least one eligible ability remains and intentionally ignore `ability_randomization_no_ability_weight`, `ability_randomization_passive_enemies`, `ability_randomization_minibosses`, and `ability_randomization_boss_spawns`. The Master Sword stand is not treated as a regular randomized statue.
- All 25 AP ability items are listed in `data/items.json` with stable item IDs, labels, classifications, and tags for trackers. No copy ability unlock is precollected by default. All 25 unlockable abilities, including Beam and Ice, use the same gating policy. `Ability Gating` defaults on under `Make the game harder`; when enabled, all 25 ability items normally enter the pool and unlock their matching abilities when received. With gating off, those unlock items are omitted from the pool. `data/abilities.json` retains the runtime IDs and gating policy. Receiving an ability item grants ownership, not an immediate ability change.
- **Random Starting Abilities** (`random_starting_abilities`, default 0): with Ability Gating on, move 0–25 unique, seed-selected ability unlocks from the item pool to starting inventory, replacing their pool slots with filler or traps according to your settings. Explicit `start_inventory` abilities and unlocks reserved by `from_pool` plando are not selected. A count larger than the remaining eligible unlocks is rejected. Kirby still has to acquire each copy ability in-game through its usual source.



## What items and locations get randomized?



Locations in which items can be found:
- All Big Chests
- All Mirror Shards
- All Rooms (Optional, not enabled by default)
- All Levers
- All Big Switches
Items that can be shuffled:
- All Mirror Shards
- All Maps
- All Vitality
- Sound Player
- All consumable items (Small Food, Energy Drink, Hunk of Meat, Cell Phone Battery, Max Tomato, Invincibility Candy)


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

Use exact item/location names from this world (or the item groups listed above) when configuring these fields.



## What other changes are made to the game?



- There is an optional setting to enable one-life mode (no_extra_lives). If you die you are instantly sent back to the Hub, and any 1Ups you receive will be immediately removed.
- **Retain Ability on Hit** (`retain_ability_on_hit`, default off, under *Make the game easier*): keeps human players' current Copy Ability when taking non-lethal damage, slipping, or being grabbed and thrown instead of dropping an ability star. CPU Kirbys, voluntary Select drops, single-use abilities (Crash, Cook, Magic), Sleep (including Narcolepsy), Droppy's ability steal, death, and native room-transition restrictions (Mini on doors, UFO entering Central Circle) keep their normal behavior. The setting is embedded in the patched ROM so it works offline on both BizHawk and mGBA.
- For a fixed one-hit challenge, set `minimum_health: 1` and `maximum_health: 1`. This removes Vitality Counters and healing filler from the pool. For a one-hit start with four upgrades, use `minimum_health: 1` and `maximum_health: 5`.
- Filler items use weighted generation rather than equal odds. Current whole-number weights are: Cell Phone Battery 25, Energy Drink 17, 1 Up 15, Max Tomato 15, Small Food 14, Hunk of Meat 9, Invincibility Candy 5.
- Goal modes:
  - `capture_the_flag`: Complete one hidden check the seed selected from your world. It counts no matter who receives the item. The updated KirbyAM client and a newly generated patch are required. If the flag is a boss, the game saves the physical defeat even when playing offline. Enter `/goal` for the rules or explicitly enter `/goal reveal` to spoil the flag location in your client.
  - `full_completion`: Explore all native completion rooms, open every chest, activate all levers and Big Switches, obtain all shards and native unlocks, and finish Dark Mind. Vitality ownership and Goal Games are not required. `/goal` shows progress on the required Archipelago checks and a hint for the first missing check alphabetically. With 10 or fewer left, it lists them all. Finishing the checks does not replace the other requirements.
  - `defeat_area_boss_count`: Defeat any `required_area_bosses` distinct area bosses (1–8, default 3). Repeats count once; Master Hand + Crazy Hand count as one. Shards and received items do not count. This setting is ignored by other goals. Count-goal seeds require the updated KirbyAM client; older clients incorrectly treat this new mode as Dark Mind.
  - `dark_mind`: Defeat Dark Mind to complete the seed.
  - `defeat_any_area_boss`: Defeat any one `* - Boss Defeat` location (Mustard Mountain, Moonlight Mansion, Candy Constellation, Olive Ocean, Peppermint Palace, Cabbage Cavern, Carrot Castle, or Radish Ruins). In this mode, collecting all Mirror Shards is not required by the goal mode itself.
    - Candy Constellation's Master Hand + Crazy Hand fight is treated as one pooled boss target (`BOSS_DEFEAT_3`).
  - `defeat_area_boss`: Defeat the area boss selected by `configured_area_boss`. The default is Master Hand + Crazy Hand (`BOSS_DEFEAT_3`). Set `configured_area_boss` to `random` to have Archipelago choose one of the eight area bosses. The client keeps the random target hidden until you enter `/goal reveal`. Replace the removed `defeat_random_hidden_area_boss` with `goal: defeat_area_boss` plus `configured_area_boss: random`.

See the [Kirby color palette gallery](https://github.com/hasherwi/Archipelago-kirbyam/blob/main/worlds/kirbyam/docs/color-palettes.md) to compare the original and additional KirbyAM starting colors. The `random_color_per_room` mode changes colors between rooms with a connected KirbyAM client on either BizHawk or mGBA. Without a connected client, the patched ROM applies only the initial color.

### Choose which traps can appear

Turn on `enable_traps` and use `trap_fill_percentage` to set the share of eligible
filler slots replaced by traps. To keep only the trap types you want, list the
others by exact item name in `exclude_trap_types`. For example:

```yaml
enable_traps: true
trap_fill_percentage: 25
exclude_trap_types:
  - Health Down Trap
  - Life Wipeout Trap
```

Valid names are Health Down Trap, Life Down Trap, Bomb Trap, Battery Drain Trap,
Life Wipeout Trap, Hub Teleport Trap, Narcolepsy, and Random Teleport Trap. Omit the list or set it to `[]` to keep
all otherwise eligible types. No Extra Lives still excludes Life Down and Life
Wipeout, and minimum health of 1 still excludes Health Down. If nothing remains,
the generator uses ordinary filler without re-enabling any excluded type.
This controls the randomized items contributed by your KirbyAM slot, not traps
sent by someone else's world or the effects of received traps.

Narcolepsy replaces Kirby's equipped ability with Sleep even if Sleep is locked.
The previous ability is lost without dropping a star, and the trap never unlocks
Sleep. It waits for a safe moment to act; another Narcolepsy received while
Kirby is asleep does not restart the nap.

Random Teleport uses reviewed Rainbow Route hub rooms for connections you
currently own. If no different connected hub is available, it can return you
to Central Circle; if you are already there, it does nothing. It waits for safe
grounded gameplay and does not send Kirby into locked areas or boss rooms.
In a restricted room or ability state, it can be consumed without moving Kirby.

### Using Archipelago's built-in `random` choice

`configured_area_boss` and `starting_kirby_color` are normal Archipelago `Choice` options. You can replace the entire generated weight mapping for either option with the scalar value `random`:

```yaml
configured_area_boss: random
starting_kirby_color: random
```

Archipelago resolves each `random` value to one concrete choice during option parsing. The generated weighted template lists only concrete choices, so `random` is documented in comments rather than appearing as another weighted sub-option.



### Custom health

`minimum_health` sets Kirby's starting HP capacity and `maximum_health` sets the
capacity after every Vitality Counter. Both accept whole numbers from 1 to 10.
The defaults are 6 and 10. Set both values together, for example:

```yaml
minimum_health: 8
maximum_health: 10
```

This starts with 8 HP and places two unique Vitality Counters, each adding 1 HP.
Equal values give a fixed capacity with no counters. The maximum must be at
least the minimum and at most 9 HP higher: there are nine unique counters.
Unsupported pairs fail generation with an explanation; they are not silently
changed. If using weighted/random values, every possible pair must satisfy
these constraints.

Minimum Health is a starting capacity, not a damage floor. Kirby can still
lose HP and die. Minimum/Maximum Health are now the only public health controls.
Starting at 1 HP excludes Health Down Trap from the pool and suppresses its
native effect. Fixed 1/1 health also excludes healing filler. Other health
ranges retain their normal filler/trap policy. Newly generated ROMs embed the
resolved bounds for native health initialization; the connected client still
reconciles AP ownership after the tutorial. Fresh emulator acceptance remains
separate from generation and host-function tests.


## What does another world's item look like in Kirby \& The Amazing Mirror?



When you find an item that is not your own, you will be able to see what it was and who it was sent to in both Bizhawk and the Archipelago Bizhawk client. The sprite for the item will still appear, but you will need to receive it via Archipelago before it's usable. When collecting a mirror shard check, the cutscene will still play as if you've received the mirror shard, however it will not be given until you receive it properly via Archipelago.

If an item sends to your own slot, BizHawk shows one local confirmation line (`You found your <item>.`) instead of separate send and receive popups.



## When the player receives an item, what happens?



Received items can show a reward sprite and play a sound in-game. The client window also shows receipt notifications when enabled.



## Trackers



Use [BlameMateo's Kirby & The Amazing Mirror PopTracker pack](https://github.com/BlameMateo/Kirby-The-Amazing-Mirror-PopTracker)
for an optional map tracker with Archipelago autotracking. Download the pack from its
[releases page](https://github.com/BlameMateo/Kirby-The-Amazing-Mirror-PopTracker/releases)
and follow the maintained [installation and support instructions](https://github.com/BlameMateo/Kirby-The-Amazing-Mirror-PopTracker/blob/main/kirby_and_the_amazing_mirror/README.md).

See the [setup guide's PopTracker section](https://github.com/hasherwi/Archipelago-kirbyam/blob/main/worlds/kirbyam/docs/setup_en.md#optional-poptracker)
for connection details and version requirements.

Enter `/goal` in the connected client to see your seed's victory condition or progress. For Capture the Flag and randomly selected area bosses, it tells you to use `/goal reveal` if you want the exact target spoiled.



\# Can I play offline?



Yes, the client and connector are only necessary for sending and receiving items. If you're playing a solo game, you
don't need to play online unless you want the rest of Archipelago's functionality (like hints). If
you're playing a multiworld game, the client will sync your game with the server the next time you connect.



## Acknowledgements



\[jiangzhengwenjz](https://github.com/jiangzhengwenjz) and other contributors — creators of the \[Kirby \& The Amazing Mirror disassembly](https://github.com/jiangzhengwenjz/katam), which was instrumental in understanding ROM internals for this integration.


## Starting ability unlocks

New seeds do not start with any copy-ability unlocks by default. With Ability
Gating on, the 24 gated unlocks, including Ice, Burning and Stone, enter the
item pool, including Beam and Ice. With gating
off, all abilities remain usable and no ability unlocks enter the pool.

An unlock only grants permission to acquire the ability normally. It does not
equip it or create an enemy, statue or projectile. Explicit `start_inventory`
counts are still honored.

Use a matching updated APWorld/client. Existing seeds keep their original
inventory and gate policy, including the historical22-ability fallback when
an old slot lacks an explicit nonempty gate list. No starting packets are
inserted into old histories. Reconnect/reset ownership recovery still uses
received item history.

Traversal requires reachable physical sources and directed routes, not merely
unlock ownership. Generation validates every enabled check after placement,
including with minimal accessibility, and refuses unsafe placements before
creating an output archive. Such a refusal is not a playable seed or a guarantee
that every possible option/seed combination will generate successfully.

## Phone a Friend

Every new seed includes one **Phone a Friend** progression item; there is no
Phone option. Receiving it unlocks new local single-player **R** calls. **L**
return/escape and tutorial calls are not locked. Ownership persists with the
authenticated native save. Cell Phone Batteries remain ordinary consumables.
For item placement, a Phone-dependent check needs at least one Goal Game that
can be reached first and replayed for batteries. Battery items are Useful, not
progression.
Before you receive Phone, its battery display is empty but charges are retained.
You start with three charges and can receive more than three; the display has
only three segments, so extra charges have no additional visual indicator.
Calls spend charges normally. Reloading or game-over still refills to three
rather than preserving a surplus, and the Battery Drain Trap still empties it.
Reconnecting does not replay already received batteries.

The Moonlight Mansion Room 18 lower-right route requires Phone ownership.
With native enemy abilities and Ability Gating off, the reviewed route additionally requires independently
reachable Rainbow Route East Hub access, native Sir Kibble Cutter and the
Moonlight Mansion Area Key when enabled. Either Room Sanity setting is supported.

Other valid settings still generate normally. Their Room 18 rule adds only
Phone ownership to the existing constraints, not a verified helper-route claim.
Helper cooperation and broader route coverage remain incomplete across option
combinations; this is not proof that every physical route or seed is safe.
See the [current admission scope](https://github.com/hasherwi/Archipelago-kirbyam/blob/main/worlds/kirbyam/dev-docs/phone-progression-admission.md).