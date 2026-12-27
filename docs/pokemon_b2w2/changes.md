# Changes and Roadblocks

Overview of the main gameplay, progression, and QoL changes in this mod compared to vanilla.

## Roadblocks and progression gates

### Gym badge gates
Main-story roadblocks work bidirectionally to support non-linear and random starting town play:
- **Basic Badge**: Unblocks Hiker Jerome midway through Route 20.
- **Toxic Badge**: Unblocks the Virbank Harbor ferry to Castelia City.
- **Insect Badge**: Unblocks Colress and the Crustle on Route 4.
- **Bolt Badge**: Unblocks Driftveil Drawbridge (via Route 5) by making Motorcyclist Charles battleable.
- **Quake Badge**: Unblocks Bianca and the Workers halfway through Chargestone Cave.
- **Jet Badge**: Unblocks Mistralton flights to Lentimas Town (and the Nature Preserve with the Permit).
- **Legend Badge**: Unblocks the Marine Tube between Undella Town and Humilau City.
- **All 8 badges**: Unblocks Victory Road at the badge check gates on Route 23.

### Key items and story gates
- **Plasma Card**: Unblocks the Team Plasma Grunts at the Route 22 entrance to Giant Chasm.
- **DNA Splicers**: Unblocks the Team Plasma Grunts at the Giant Chasm exit to Route 23.
- **Colress MCHN**: Clears Crustle in Seaside Cave to reach Route 21 and allows boarding the Route 21 Plasma Frigate.
- **Permit**: Unlocks flights from Mistralton City to the Nature Preserve (also needs Jet Badge).
- **Magma Stone / Lunar Wing**: Gate the Heatran (Reversal Mountain) and Cresselia (Marvelous Bridge) legendary encounters.
- **Light Stone / Dark Stone**: Either stone works at Dragonspiral Tower Top in both Black 2 and White 2 to awaken Zekrom/Reshiram (unlocking Kyurem and the DNA Splicers after defeating Ghetsis).
- **Iron Key / Iceberg Key**: Unlock the Iron (Registeel) and Iceberg (Regice) chambers in Underground Ruins via the APtransceiver World State menu (Rock Peak / Regirock is available by default).

### Extra Logic gates (`extra_logic`)
- **`main_path`**: Adds `TM94 Rock Smash` boulders in Desert Resort and Route 13, `Member Card` for the PWT Gate, `Vs. Recorder` (or Surf) for Village Bridge, bidirectional Strength boulders in Relic Passage and Route 13, a Cut trail between Pledge Grove and Anville Town, the `S.S. Ticket` + `Summer` ferry between Castelia and Undella, and `Liberty Pass` for Liberty Garden.
- **`post_game_included`**: Opens postgame Unova pre-Hall of Fame via `Journal` (Skyarrow Bridge), `Machine Part` (Marvelous Bridge), `Explorer Kit` (Clay Tunnel), `Storage Key` (Twist Mountain from Clay Tunnel), `Enigma Stone` (Twist Mountain from Route 7), `Rule Book` (Tubeline Bridge), `GB Sounds` (Route 14 Gate), `Parcel` (Striaton <-> Route 3), and Cut / `Spring` gates in Pinwheel Forest (also unlocks all 18 starting towns).
- **`all`**: Combines `main_path` and `post_game_included`, plus subterranean `TM94 Rock Smash` cave links between Wellspring Cave / Mistralton Cave and Clay Tunnel.

### Field moves, seasons and days
- **HMs, Flash and Rock Smash**: Cut, Fly, Surf, Strength, Waterfall, Dive, Flash, and Rock Smash (with Extra Logic `main_path`/`all`).
- **Seasons and days**: Spring/Summer/Autumn/Winter and Sunday-Saturday are shuffled items that unlock seasonal and day-specific checks. You start with one random season and one random day and can swap between any unlocked ones in the APtransceiver World State menu (some are needed for certain checks).

## APtransceiver
The Xtransceiver (on START button) is replaced with the APtransceiver, giving access to:
- **PC**: Access Pokémon storage from anywhere.
- **Field Moves**: Teleport (usable anywhere, including indoors and caves), Dig, Fly (to visited towns once you have HM02 Fly), and Flash (once you have TM70 Flash).
- **Services**: Free on-demand Move Reminder, Move Deleter, and Name Rater.
- **World State**: Switch to any unlocked season or day of the week, and switch the Underground Ruins chamber (Rock Peak, Iron, Iceberg).
- **AP Info**: View recent received items, change the Check Log Filter, and check per-goal progress breakdowns (remaining badges, legendaries, top trainers, TMs/HMs, and World Leaders by region).
- **Modifiers**: Live in-game toggles and sliders for QoL, training, audio, and cosmetics (Auto-Run, Bike Everywhere, Blind Trainers, Fast Fishing, Auto-Dowsing, More Uncaught Encounters, Catch Rate / Guaranteed Catch, Shiny Rate, EXP Multiplier, EXP All, Catch EXP, Fast Level Up, Skip Move Confirmations, Skip Evolution, Auto-Scale, Guaranteed Escape, Fast HP Bars, Instant Text, Hold A Turbo, Short Fanfares, Skip Nicknames / Dex Registration, TM/HM Fully Compatible, Max Friendship, Fast Eggs, Music Randomisation, Surf/Bike/Low-HP/Gym Final Mon music toggles, and Randomised Back Sprite costumes).
- **Perma Repel**: Quick toggle on the root menu to disable all random wild encounters.

## World Leaders, Starting Town & Scaling
- **World Leaders**: Optional Gen 1-4 Gym Leaders (32) and Champions (5, including Steven & Wallace and Red) spawned across Unova with custom dialogue, VS cut-ins, post-battle gifts, and Trainersanity support.
- **Starting Town Randomisation**: Swaps your Aspertia house into another Unova town (13 main-story towns, or 18 with postgame Extra Logic), automatically enables Living Room Starter, and adapts spheres and level scaling to your starting town.
- **Level Scaling & Level Caps**: Optional sphere-based wild and trainer scaling (`adjust_levels`, `modify_levels`) with level-appropriate evolutions and leader healing items, plus optional level caps (`badges`, `items`, `items_badge_gated`, `sphere`) that unlock to Lv. 100 after Hall of Fame. Item-based level caps gate Gym Leaders only.

## Missables & Relaxed Check Requirements
- **Autocollected missables**:
  - Clyde's gifts and Gym trainers (in trainersanity) autocollect when you defeat the corresponding Gym Leader if you skipped them.
  - Missable Opelucid City gifts autocollect after Drayden's Kyurem talk.
  - Missable trainers/items on the Route 21 and Giant Chasm Plasma Frigates autocollect upon finishing their respective Frigate sequence if skipped.
- **Simplified NPC gift requirements**: Restrictive species, stat, held-item, IRL time-of-day, and external-app requirements have been removed so checks can't softlock (e.g. Abundant Shrine Elder no longer needs Dream Radar, Village Bridge Fisherman no longer needs the daily quest, Marine Tube no longer needs a Poison Barb, Accumula Town size/species checks and Humilau Nurse's Luvdisc check are bypassed, Mistralton Pilot's type check and Driftveil Luxury Suites' TM move check are bypassed, and time-of-day checks are always active). These may be changed later if I can think of how to add their requirements nicely.
- **Frigate changes**: All four Plasma Frigate appearances are isolated from each other so progressing or clearing one does not break or lock out checks on the others.
- **Respawning legendaries & Abyssal Ruins**: Stationary legendaries respawn on flee or defeat when re-entering the area, and Abyssal Ruins step/wave ejection limits are removed.

## Evolutions, QoL & Story Speedups
- **Solo and anytime-friendly evolutions**:
  - Trade evolutions are converted to level-up (Lv. 37) or held-item level up evolutions (day or night) so every evolution is obtainable without trading.
  - Single branch time-of-day evolutions (Budew, Riolu, Chingling, Happiny, Gligar, Sneasel) evolve at any time of day; Eevee keeps Day/Night so Espeon and Umbreon both remain obtainable.
  - With randomised level up movesets enabled, moves required for move-based evolutions (e.g. Ancient Power, Rollout, Double Hit, Mimic) are preserved in their learnsets so those Pokémon can still evolve.
- **General gameplay QoL**: Faster saving, always-forgettable HMs, and reusable evolution stones / held evolution items.
- **Optional story skips** (configured in YAML): `faster_story` (skips or trims non-essential cutscenes, Xtransceiver calls, the Route 19 catching tutorial, 3D cinematic movies, and Pokémon Center healing animations), plus `skip_intro`, `living_room_starter`, `skip_pokestar_studios`, `skip_pwt`, and `skip_join_avenue`.