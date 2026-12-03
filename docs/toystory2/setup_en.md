# Toy Story 2 - Setup Guide

This guide walks you through installing and playing the Toy Story 2: Buzz Lightyear
to the Rescue randomizer for Archipelago. You can play the **PS1 version** (in the
BizHawk emulator) or the **PC version**. Both play the same randomizer, and both use
the same **Toy Story 2 Client**, which sets most things up for you.

## Required Software

For both versions:

- [Archipelago](https://github.com/ArchipelagoMW/Archipelago/releases) 0.6.7 or later.
- The latest `toystory2.apworld`.
- Optional: [Universal Tracker](https://github.com/FarisTheAncient/Archipelago/releases)
  for the Tracker and Map tabs and `/explain` (see
  [Tracking Your Progress](#tracking-your-progress-optional)).

For the **PS1 version**:

- [BizHawk](https://tasvideos.org/BizHawk/ReleaseHistory) 2.10 or later (the latest
  release is recommended). Other emulators are **not** supported.
- A legally obtained copy of **Toy Story 2: Buzz Lightyear to the Rescue** (PS1,
  NTSC-U, serial `SLUS-00893`) as a disc image (`.cue`, `.chd`, `.iso`...). Other
  regions are **not** supported, and **revision (REV) releases will not work**. The
  client cannot detect a wrong disc: it will connect and then behave incorrectly, so
  check this first if things look wrong from the very start.
- You do **not** need to download `ts2.lua` separately any more. It's inside the
  apworld, and the client keeps the current copy in `Archipelago/data/lua/` for you.

For the **PC version**:

- A legally obtained copy of the Toy Story 2 PC game, installed (you'll point the
  client at its `toy2.exe`).
- Three add-ons in the game's folder. The client downloads and installs all three for
  you from their official releases, but you can also get them yourself:
  - [**ToyStory2Fix**](https://github.com/cheeseandcereal/ToyStory2Fix/releases/latest):
    fixes the game for modern PCs, and loads the Archipelago plugin. (Extract its ZIP
    into the game's folder.)
  - [**dgVoodoo2**](https://github.com/dege-diosg/dgVoodoo2/releases): the graphics
    wrapper the game needs on modern Windows. (From its ZIP, copy `DDraw.dll` and
    `D3DImm.dll` from `MS\x86`, plus `dgVoodoo.conf` and `dgVoodooCpl.exe`, into the
    game's folder.)
  - [**ToyStory2AP**](https://github.com/woodys-workshop/ArchipelagoToyStory2PC/releases),
    the Archipelago plugin. Use the release with the same version as your apworld (for
    `toystory2.apworld` 4.0.0, `v4.0.0`): each plugin release is made for one apworld
    version. (From its ZIP, put `ToyStory2AP.asi` and `ToyStory2AP.ini` in the game's
    `scripts` folder.)

## Installing the APWorld

1. Double-click `toystory2.apworld`, or place it in your Archipelago install at
   `Archipelago/custom_worlds/`.
2. Launch `ArchipelagoLauncher.exe` once so it registers the world. You should now
   find **"Toy Story 2 Client"** in the list on the right side.

> **When updating to a new version, close the Archipelago client completely and
> reopen it.** Archipelago loads apworlds at startup, so reconnecting on its own will
> keep using the previously loaded copy. This matters most for the map page, whose
> data ships inside the apworld.

## Generating a Game

1. Create your options file (YAML). After installing the `toystory2.apworld` file,
   you can generate a template within the Archipelago Launcher by clicking
   `Generate Template Settings`.
2. Follow the general Archipelago instructions for
   [generating a game](https://archipelago.gg/tutorial/Archipelago/setup/en#generating-a-game).

The same seed works on either version: the PS1 / PC choice is made in the client, not
in your YAML.

## Playing on PS1 (BizHawk)

### First-time BizHawk settings

Open `EmuHawk.exe` once and change these settings:

- Under `Config > Customize`, check "Run in background" so the client stays connected
  while you're tabbed out of EmuHawk.
- Under `Config > Preferred Cores > PSX`, select **Nymashock**.
- Open any PlayStation game and go to `Config > Controllers…` to set up your inputs
  (`Controllers…` can only be clicked with a game loaded).
- Consider clearing keybinds in `Config > Hotkeys…` you don't intend to use (select
  one and press Esc).

### Connecting

1. Open the **Toy Story 2 Client** from the Archipelago Launcher and choose **PS1**.
2. Type your room's address and port (e.g. `archipelago.gg:38281`) in the box at the
   top and click Connect.
3. At `Enter slot name:`, type your slot name (and the room's password, if it asks).
   The client checks them with the room right away, so a typo is caught here.
4. The client opens BizHawk with your game. The first time, it asks where BizHawk
   (`EmuHawk.exe`) and your disc image are, and remembers them in `host.yaml`.
5. BizHawk fast-forwards through the boot with the sound off, skips the intro, and
   starts `ts2.lua` on the main menu, which logs you in. Start your save as normal.

`/launch` opens BizHawk again if you close it. If you'd rather open BizHawk yourself,
set `launch_bizhawk: false` (see [host.yaml settings](#hostyaml-settings)) and follow
the next section.

### Loading ts2.lua yourself (only if you open BizHawk yourself)

1. Open your Toy Story 2 (NTSC-U) disc image in EmuHawk and press Start at the first
   title screen to reach the **title screen after pressing Start** (the main menu).
   It's safe to sit here: pressing Start doesn't enter your save.
2. Go to `Tools > Lua Console` (it must stay open while playing). Avoid clicking
   "TAStudio" below it in the menu; it's known to delete your savefile.
3. `Script > Open Script…` and open **`ts2.lua` from `Archipelago/data/lua/`**. It
   must be opened from there: from anywhere else it fails with
   `socket.lua: The specified module could not be found`.
4. Connect the client to your room as above.

> **Load `ts2.lua` on the title screen after pressing Start.** Your starting items
> (moves, levels, laser...) are applied when the script first attaches. Loaded
> mid-level, on the level-select map, or during a cutscene, your starting inventory
> may not be applied and the game can behave as if you have nothing. (The automatic
> start always does this for you.)

### Reconnect on the map or title screen, not mid-level

When the client reconnects, it re-syncs your full state (received items, checked
locations...) back into the game. If that happens **inside a level**, it can collide
with the level's own state (for example coin counts or checks that look wrong until
you leave and re-enter). So before reconnecting, reloading `ts2.lua` or restarting
BizHawk, return to the **level-select map** or the **title screen**. Progress made
offline is fine; it re-syncs the next time you connect.

### Checking your connector version

When `ts2.lua` loads, it prints its version to the Lua Console, for example
`[TS2] Archipelago combined script loaded!  (connector v4.0.0)`. If that doesn't match
the release you installed, BizHawk is running an old copy: reload it from
`Archipelago/data/lua/`.

## Playing on PC

### Connecting

1. Open the **Toy Story 2 Client** from the Archipelago Launcher and choose **PC**.
2. The first time, a file picker opens: choose the game's `toy2.exe`. The client
   remembers it in `host.yaml`.
3. If the game's folder is missing the Archipelago plugin, **ToyStory2Fix** or
   **dgVoodoo2**, the client offers to download them from their official GitHub
   releases and install them. Click **Install**. The plugin it installs is always the
   one made for your apworld's version.
4. Type your room's address and port in the box at the top and click Connect, then
   your slot name (and password) at `Enter slot name:`.
5. The client puts your room into the plugin's `ToyStory2AP.ini` and starts the game,
   which connects by itself. In the game, **F8** opens the Archipelago chat and
   commands window.

`/launch` starts the game again, `/pcgame` chooses a different `toy2.exe`, and
`/pcparts` installs anything missing and checks for updates.

### Updates and your settings

- Once a session, the client checks for a newer ToyStory2Fix, and whether the plugin
  matches your apworld's version (after you update the apworld, say), and **asks before
  updating**. Your own settings files (`scripts\ToyStory2Fix.ini`, `dsound.ini`,
  `dgVoodoo.conf`) are never replaced. A plugin update brings that build's own
  `ToyStory2AP.ini`, with your room put back in.
- In `ToyStory2AP.ini` the client only ever fills in your room: `Enabled`, `Server`,
  `Slot` and `Password`, on the lines the plugin already has. Everything else in that
  file belongs to the plugin; leave it as the plugin shipped it.
- If a dgVoodoo2 or ToyStory2Fix installed this way doesn't suit you, change its
  settings with `dgVoodooCpl.exe` (in the game folder) or `scripts\ToyStory2Fix.ini`
  (resolution, windowed mode and more).
- Already have a different DirectDraw wrapper (DDrawCompat, cnc-ddraw...) in the game
  folder? Any `DDraw.dll` there counts, and the client won't install dgVoodoo2 over it.

## host.yaml settings

The client keeps these in your Archipelago `host.yaml` and asks for any that are
missing the first time they're needed. You can edit them there any time.

| Setting | What it is |
|---|---|
| `bizhawkclient_options: emuhawk_path` | BizHawk's `EmuHawk.exe` (PS1) |
| `toystory2_options: disc_image` | Your Toy Story 2 (NTSC-U) disc image (PS1) |
| `toystory2_options: launch_bizhawk` | `true` (default): the client opens BizHawk for you. `false`: you open it yourself (PS1) |
| `toystory2_options: pc_game` | The PC game's `toy2.exe` (PC) |

## Tracking Your Progress (optional)

You have two ways to track which checks you've found and which are currently in
logic. You can use either, or both.

### PopTracker pack (separate window, with auto-tracking)

Install [PopTracker](https://github.com/black-sliver/PopTracker/releases) and load
the Toy Story 2 pack. It can connect directly to your Archipelago slot to
auto-track items and checks as you play, and shows per-level maps. See the pack's
own readme for connection details.

### Universal Tracker (tabs inside the Toy Story 2 Client)

With Universal Tracker installed, the Toy Story 2 Client gains two extra tabs, both
inside the same window you already use:

- **Tracker Page**: a live list of exactly which locations are currently reachable,
  computed from this game's own logic and updating as you collect items.
- **Map**: a visual map view built from the same maps and pin positions as the
  PopTracker pack, covering every level plus Level Select and the boss map. It
  follows along as you play, switching to whichever level you're currently in.

Both show what is *reachable*, not what you are holding. If Universal Tracker isn't
installed, the client says so when it opens, with a link to get it.

To install:

1. Download the latest `tracker.apworld` from the
   [Universal Tracker releases](https://github.com/FarisTheAncient/Archipelago/releases).
   Use the release that matches your Archipelago version, or it won't load.
2. Install it the same way you installed the Toy Story 2 apworld (double-click it,
   or drop it in your Archipelago `custom_worlds` folder).
3. Launch the **Toy Story 2 Client** as usual; the tabs appear automatically.

You do **not** need to keep your `.yaml` file around. This world supports Universal
Tracker's yaml-less tracking, so the seed's actual options (skips difficulty, game
mode, coinsanity settings, randomly chosen starting levels...) are restored from the
seed itself and the tracker matches your real game.

How coins appear on the map depends on your **Coinsanity Checks Bundle Size**:

- **Size 1** (the default): every coin is its own check, so coins are shown
  individually at their exact positions.
- **Size 2 and above, or Coinsanity Checks All Coins**: coins are grouped into
  `Coin Bundle N` checks. A bundle has no single position of its own, so each level
  instead gets one **Coin Bundles** pin, placed where the PopTracker pack draws its
  coin counter, on both the level map and Level Select.

If you'd rather have the tracker in a separate window, you can still launch
**Universal Tracker** directly from the Archipelago Launcher and connect to your
slot; both approaches use the same logic.

## Star Command Missions (optional)

Star Command Missions add a second goal on top of your normal one. In your YAML you
switch on the kinds of check you want as missions (Race, Hamm, Boss, Hidden and
Missing Toys tokens, and returning Mr. Potato Head's parts) and the seed picks a
pool of them at random. Every mission you complete gives you a **Mission Star** on top
of that check's normal item, and the goal also needs the number of stars you asked for.
Mission Stars sent to you (with `/send`, or as starting items) count too.

- The **Missions** tab in the Toy Story 2 Client (it only appears when your seed has
  missions) lists them level by level and shows how many stars you still need.
  `/missions` prints the same list.
- With **Hamm** missions and Hamm's Shop on, Hamm's mission is the most expensive item
  in each shop, and that item *is* the Mission Star.
- The Final Showdown stays locked until you have the stars, in both Open and Linear
  mode. The level select shows how many you still need.

## Challenge Options (optional)

These live in the **Challenge** group of your YAML.

- **Death Link:** dying in your game sends a death to everyone else with Death Link
  enabled, and their deaths will kill you. Deaths received while you are not in a
  playable level are queued and applied once you are back in a level.
- **Progressive Battery Capacity:** Buzz's health starts capped at 3. Each
  *Progressive Battery Capacity* item raises the cap: 3, 6, 9, 12, then 14.
  - **Extra Battery Capacity** adds two more steps, 17 and 20. The health bar
    stretches to fit, so it looks a little odd above 14, but it works.
  - **Rechargeable Battery Capacity** adds one more item after the last step. Once
    you have it, any damage Buzz takes is put straight back. Death links still kill
    him.
  - Both need Progressive Battery Capacity on.
- **Lives Carry More Weight:** when Buzz dies, he is sent back to the Level Select
  as soon as he respawns, so the level or boss fight starts over.
  **...Spare Death Links** lets deaths from other players' death links off the hook.

These make the game much harder. Raise the Extra Battery and 1 Life filler weights,
and keep Start Every Level With Full Health and Never Game Over on. With a battery
cap, "full health" means your current cap.

## Playing Co-op on One Slot

Two players can connect to the same slot, each with their own game, and share one
run. Checks and items are shared by Archipelago as usual. With Coinsanity off, the
coins you pick up are shared too: they disappear from your partner's game and count
toward their coin counter as well.

## Ending a Session

You can stop any time: just close the game (and BizHawk on PS1). When you come back
and connect again, the server puts everything back, including the items you were sent
while you were away. On PS1, reconnect from the map or title screen as described
above.

## Troubleshooting

### PS1

- **No starting items / nothing unlocked:** `ts2.lua` was loaded off the title
  screen. Return to the title screen after pressing Start (the main menu), reload
  `ts2.lua`, and reconnect.
- **BizHawk didn't open:** check `emuhawk_path` and `disc_image` in `host.yaml`
  (see [host.yaml settings](#hostyaml-settings)), then type `/launch`.
- **Client stuck on "Awaiting connection to BizHawk":** the client keeps the right
  `ts2.lua` in `Archipelago/data/lua/` and replaces an older copy there when it starts.
  Open `ts2.lua` from that folder. If the Lua Console shows "Waiting for Python client
  to write settings..." with no version number after it, that copy is from an old
  release.
- **`socket.lua: The specified module could not be found`:** `ts2.lua` was loaded from
  the wrong place. Open it from `Archipelago/data/lua/`.
- **Coin counts, checks, or unlocks look wrong after reconnecting:** you reconnected
  or reloaded the script inside a level. Return to the map or title screen and
  reconnect from there.
- **Wrong game/version:** this randomizer targets the NTSC-U release (`SLUS-00893`).
  Other regions are not supported. MAKE SURE YOU DON'T HAVE A REV VERSION! IT WILL
  NOT WORK!
- **Debug log:** `ts2.lua` keeps a log called `ts2_debug.txt` in
  `Archipelago/data/lua/ts2_debug/`. If the game freezes mid-level it also saves
  `ts2_freeze_dump.bin` there, and each automatic start writes `ts2_boot_log.txt`.
  Send them with any crash or bug report. The **Turn Debug Off** option (Debug group)
  switches the debug log off for a seed.

### PC

- **The game plays like the normal game (F8 does nothing):** the Archipelago plugin
  didn't start. Make sure `scripts\ToyStory2AP.ini` is the one that came with your
  plugin build (the plugin can stop silently on an INI from a different build), and
  that ToyStory2Fix is installed (`/pcparts`).
- **Which plugins loaded:** ToyStory2Fix's loader keeps a log next to `toy2.exe` called
  `dsound-toy2.log` that lists every plugin it loaded. Send it with any PC bug report.
- **"Windows won't let me write into..." when installing:** the game is in a folder
  Windows protects (like Program Files). Move the game to another folder and choose
  its `toy2.exe` again with `/pcgame`.
- **Couldn't download from GitHub:** check your internet connection and try `/pcparts`
  again later. The client also shows each add-on's download page to install it by hand.

### Both

- **Map or tracker tab looks out of date after updating:** close the Archipelago
  client completely and reopen it. Apworlds are loaded at startup, so reconnecting on
  its own keeps using the previously loaded copy.

## Credits

The PC version is built on other people's work. None of it ships with the apworld:
the client downloads each piece, unmodified, from its own official releases.

- **ToyStory2Fix**: originally by RibShark, continued in AndetSTK's fork, and now
  maintained by cheeseandcereal
  ([github.com/cheeseandcereal/ToyStory2Fix](https://github.com/cheeseandcereal/ToyStory2Fix)).
  GPL-3.0. Its plugin loader (`dsound.dll`) is **DxWrapper** by Elisha Riedlinger, and
  it uses code from ThirteenAG's WidescreenFixesPack.
- **dgVoodoo2** by Dege ([dege.fw.hu](http://dege.fw.hu/),
  [github.com/dege-diosg/dgVoodoo2](https://github.com/dege-diosg/dgVoodoo2)). Freeware;
  the client uses its files unmodified, as Dege's terms ask.
- **ToyStory2AP**, the PC version's Archipelago plugin, by cheeseandcereal
  ([github.com/woodys-workshop/ArchipelagoToyStory2PC](https://github.com/woodys-workshop/ArchipelagoToyStory2PC)).
- The PS1 side runs in [BizHawk](https://github.com/TASEmulators/BizHawk), and the
  Tracker and Map tabs come from
  [Universal Tracker](https://github.com/FarisTheAncient/Archipelago).