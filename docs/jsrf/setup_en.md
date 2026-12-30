# Jet Set Radio Future Setup Guide

## Required software

- [Archipelago](https://github.com/ArchipelagoMW/Archipelago/releases/latest) 0.6.8 or newer, to make your options
  file and generate.
- `jsrf.apworld`, release v1.11a.
- JSRF Unleashed with the Archipelago client built in, for Windows or Android:
  - `JSRF-Unleashed-Archipelago-0.6.11-ap6-windows-x86_64.zip`, for Windows 10 or 11, 64-bit, with graphics drivers for
    OpenGL 3.3;
  - `JSRF-Unleashed-Archipelago-0.6.11-ap6-android-arm64.apk`, for Android 10 or newer on a 64-bit (arm64) phone or
    tablet with OpenGL ES 3.0.

  They and `jsrf.apworld` are on the Releases page of the jsrf-archipelago repository.
- Your own copy of Jet Set Radio Future (USA): the game's files, or a disc image of it. No game files come with the
  download.

You don't need a separate client: the game connects to Archipelago by itself.

## Installing the world

1. Close the Archipelago Launcher if it is open.
2. Copy `jsrf.apworld` into the `custom_worlds` folder of your Archipelago install, for example
   `C:\ProgramData\Archipelago\custom_worlds`. **Install APWorld** in the Launcher does the same.

## Making your options file

Open **Options Creator** in the Launcher and pick Jet Set Radio Future. The options are grouped as on that page:

- **Goal:** Defeat Gouji, or Jet Ranks (with how many Jets you need).
- **Gouji's Tower:** what opens the Tower: Graffiti Soul items, and optionally tag spots and Street Challenges.
- **Starting Out:** your starting area and starting character. Tick **Random?** for a random pick.
- **Upgrades:** Progressive Health (start with 10% health; 4 items take it to a full bar) and Progressive Spray Cans
  (start able to hold 10 cans; 9 items take it to 99). Both off by default.
- **Checks:** which kinds of checks are in the seed (see the game page for the full list).
- **Traps:** how many traps take the place of refills (Traps By, Trap Percent or Trap Count) and how they are mixed
  (Trap Mix). Off by default.
- **Multiworld:** Hint Points Items (how much of the filler is Hint Points, 10% by default) and Hint Points Value (how
  much of a hint each one is worth, a quarter by default).

Then generate the game the usual Archipelago way, or give the file to whoever hosts. The archipelago.gg website can host
a JSRF game you generated yourself, but it can't generate one, because JSRF is a custom world.

## Joining a game

1. Unzip the download anywhere and run **JSRF Unleashed.exe**. The first time, Windows may say it protected your PC
   (the program isn't signed): click **More info**, then **Run anyway**. It then asks where to keep its settings, and
   where your game is: the folder with `default.xbe` in it, or the folder with your disc image (`.iso`), which it offers
   to unpack once.
2. In the game's window (the menu bar is hidden in full screen; F11 switches), open **Archipelago > Connect...** and
   enter the server (for example `archipelago.gg:12345`), your slot name and the room's password, if it has one. It
   remembers them and connects by itself next time.
3. Start a **New Game** in an empty save slot. Corn explains the rules and names your starting area, then sends you to
   the free-skate Garage.

**On Android:** install the APK (Android asks you to allow installing apps from your browser or file manager the first
time). On the first start, pick your disc image (`.iso`), which it unpacks once, or copy the game's unpacked folder over
USB to `Android/data/com.jumatt.jsrfunleashed.archipelago/files` and name it `game`. The Connect screen opens by itself
the first time; later it's under the settings gear > **Archipelago > Connect...**. The menu items below are in the same
place.

To keep playing later, start the game and load the same save: it connects by itself.

A save is tied to its seed, and a save from another seed sends nothing. Keep one save slot per seed.
**Archipelago > Use This Save** ties the loaded save to your seed anyway.

## Playing

- The Garage is your hub. Use its doors to reach the areas you have unlocked. Skate into an area you don't have yet,
  and Corn stops you and sends you back.
- An area's Street Challenges open when you have its Mystery Tape item. You can still pick up the tape lying in the
  level: that is a check of its own.
- Roboy offers an area's Test Runs once you hold every Graffiti Soul of that area. After a Test Run you are brought back
  to the free-skate Garage.
- Corn in the Garage tells you what your goal still needs. With the Gouji goal, once everything is in, he asks whether
  you want to go to Gouji's Tower. Say Yes to go, or No to come back to it later.
- Notices at the bottom left show what you found, what you received and what you sent.
- **Archipelago > Tracker...** (or F4) opens a tracker beside the game: what you can get now, area by area.
- The tracker's **Hints** page asks for hints on your Area Unlocks, Mystery Tapes, Gouji's Tower Unlock and characters,
  paid with the hint points Archipelago gives for your checks plus your Hint Points items. It also lists every hint
  about your items or your world, whoever asked for it. In the game, tag spots whose place holds a hinted item show
  green markers, and the pause map shows hinted tags, souls and characters in green.
- Graffiti Souls look like Archipelago items. Their glow shows what they hold: plum for a progression item, blue for a
  useful one, white otherwise.
- **Archipelago > Custom Graffiti...** puts your own pictures on the game's graffiti designs.
- **Archipelago > Play Offline...** makes a seed for JSRF alone in the game, with these options and rules, and plays it
  with no server. The tracker and its hints work offline too.
- For chat and Archipelago's other `!` commands, run the Archipelago Text Client beside the game, connected to the same
  slot.

## Troubleshooting

- **The tracker says "Waiting for the game":** it only hears from the game while the game runs, not while it is paused,
  loading or on the title screen. Keep playing and it fills in.
- **"Seed made with JSRF v...; this JSRF Unleashed is for v...: some checks may not work"**: use the `jsrf.apworld` and
  the download of the same release, or generate a new seed with this release's `jsrf.apworld`.
- **Something else went wrong:** report it on the jsrf-archipelago repository and attach `last-run.log` and the `logs`
  folder. They are beside **JSRF Unleashed.exe** if you keep the settings in its own folder, and in
  `%LOCALAPPDATA%\JSRF Unleashed` otherwise. On Android they are in
  `Android/data/com.jumatt.jsrfunleashed.archipelago/files/Logs`.