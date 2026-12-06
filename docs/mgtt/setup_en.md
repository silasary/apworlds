# Installing Mario Golf: Toadstool Tour Archipelago

## 1.1.1-rc4 Options Creator

Select guaranteed clubs from the equipment list in the Archipelago player-options
form. For a text-based creator, the accepted woods are 1W, 3W and 4W; the irons
are 3I through 9I; the wedges are PW, AW and SW. The putter choices are
30 ft Putter, 100 ft Putter and 200 ft Putter. For example:

```yaml
guaranteed_starting_clubs: [1W, 7I, SW, 30 ft Putter]
```

General Accomplishment Checks is the parent switch. Leave it on and turn
Include Rare Shots off to remove just the hole-in-one, albatross, 50-foot
putt, bunker chip-in and 100-yard hole-out. Single-drive and cumulative
distance checks each have their own switch under General Accomplishments.
The 300-yard drive has live confirmation. The final 100,000-yard driving and
over-1,000-foot holed-putt thresholds still need end-to-end confirmation.

Locked native golfer portraits and main-mode icons dim by default. Older
YAMLs with an explicit visual setting retain that preference.

## 1.1.1-rc3 custom starts

Choose **Guaranteed Starting Clubs and Putter Lengths** to begin with specific
equipment. For example, `guaranteed_starting_clubs: [1W, 7I, 30 ft Putter]`
gives each golfer the driver, seven iron and short putter. Pinned equipment
counts toward the starting quantities. Pinning extra pieces expands the bag.
Set Starting Woods, Irons or Wedges to customize its composition; when all
three are zero the existing Starting Clubs or Balanced Bags setting applies.
Balanced Bags always includes at least one of each type. Vanilla clubs start full.

Use **Follow Club Distribution** for shared lengths with global bags and
independently rolled lengths with character bags. Shuffle Putter Ranges and
Approach Shot must be on for lengths to be restricted. Specific putters are
guaranteed for everyone in either scope.

Guaranteed Starting Modes and Courses count toward their starting totals.
At least one of Tournament and Ring Attack is included. Course selection
applies to regular and Star course access; Ring Attack uses its own sequence.

Tighter Equipment Logic budgets regular tournament placements and Ring Attack
according to course difficulty. The final two courses and every Star tournament
require a Star golfer whose own bag has a wood, iron, wedge and 30-foot putter.
For Star tournaments the same golfer must also have either the 100- or 200-foot
putter. This applies to top-three finishes, first place, winning any Star
tournament, and tournament victory goals.
Players can enter and earn checks earlier. Seven Under With Each Golfer and
Rare Shot Accomplishments can be switched off independently when generating.

## 1.1.1-rc2 testing update

Use `/mgtt_checks` to see server-confirmed progress by category, or
`/mgtt_checks Lakitu Valley` to list the matching checks in your slot.
The client now reads single-hole coin feats from the banked player scorecard.
Congo Canopy Front 9 can also report directly from its finished scoreboard.
New seeds require access to Stroke Play or Tournament before the generator
can rely on the generic birdie, albatross, 300-yard drive or individual
putt-distance checks. Early clears in other modes still count.

This is an APWorld-only stability candidate using the **unchanged 1.1.0 game patch**.
Existing 1.1.0 rooms retain their items, locations, goals and checked history.
Close the client before replacing mgtt.apworld, then reopen and reconnect.
Do not generate a replacement room to update an existing game.

New-room options `accomplishment_checks`, `course_accomplishment_checks`, and
`golfer_accomplishment_checks` remove whole feat packages when set to false.
All default to true, preserving existing YAMLs. Excluding a location is not the
same as removing it. A reduced pool must still hold all shuffled items.

For coin reports, run `/mgtt_coins`: it shows the current P1 card plus confirmed
and pending per-golfer totals. Stay connected before playing. Old imported
scorecards are baselined, not automatically awarded. Use one gameplay client
per slot. Unacknowledged absolute coin totals now have a local backup.

If an older seed's save has blocked Ring Attack clears, back up that card, connect
to the correct room, return to **character select**, and use `/mgtt_ring_replay`.
This resets only imported, unreported Ring Attack stars so you can replay those
levels. It preserves AP-confirmed clears, all other save data and the server's
check history. It does not cheat in checks or items. Wait for the repair message
before entering Ring Attack. Re-clearing levels on a clean card can also recover
from the old seed baseline while the client observes Ring Attack play.

The optional 1.1.1-rc1 PopTracker marks removed accomplishment packages inactive;
1.1.0's tracker still tracks inventory but does not know these new switches.

The installation instructions below apply to the unchanged base patch.

## What you need

- Archipelago. **0.6.7 is the tested compatibility baseline** and the minimum declared by this APWorld.
- Dolphin for GameCube emulation.
- Your own clean **USA GFTE01** Mario Golf: Toadstool Tour ISO, exactly **1,459,978,240 bytes**.
- The official **1.1.0 APWorld and matching patch**. The PopTracker is optional.

Required clean ISO SHA-256:

`08a1f0c1f7336418fa814a19907f2094d81062d5e7636ab096a43c41132410f0`

Patched 1.1.0 ISO SHA-256:

`859b850cf14546404f0c2556b62dcb39451177edf071a9ace5e550d5c146dca0`

Another region, an already-patched image, or an RVZ file is not valid patch input. If you use RVZ, convert your own dump back to ISO in Dolphin first; the resulting clean ISO must pass the checksum.

## 1. Install the APWorld

Close Archipelago and the MGTT client. Put **mgtt.apworld** in Archipelago's **custom_worlds** folder. Remove older or duplicate MGTT APWorlds from that folder, then restart Archipelago.

Keep the file named **mgtt.apworld**. Do not unzip it or rename it to include a version number. A ZIP-based internal format is normal.

The game is listed as **Mario Golf: Toadstool Tour**. Use the MGTT client entry in the launcher, not the generic text client.

## 2. Patch your own ISO

Extract the outer release bundle or the standalone Patch ZIP into a normal folder. Inside it you should have:

- `MGTT-1.1.0.mgttpatch`
- `Apply Patch.cmd`
- `Apply-MGTTPatch.ps1`
- `mgtt_patch.py`

### Windows — drag and drop

Keep exactly one .mgttpatch in that folder. Drag your **clean ISO** onto **Apply Patch.cmd**. Follow the prompts, wait for success, and use the newly created ISO. This Windows route uses PowerShell and does not require Python.

Do not run the command file from inside the ZIP preview. The inner patch is itself a ZIP-based container, but its filename must end in **.mgttpatch**, not **.mgttpatch.zip**. Turn on filename extensions in Explorer if unsure.

### Python alternative — Windows, macOS or Linux

Install Python 3.10 or newer if necessary. In **PowerShell or Terminal**, change to the extracted patch folder and run:

```text
python mgtt_patch.py apply "clean.iso" "MGTT-1.1.0.mgttpatch" "MGTT-Archipelago-1.1.0.iso"
```

On macOS/Linux, use `python3` if that is your Python command. Replace the filenames with full quoted paths if they are elsewhere.

This is a shell command, **not** Python code: do not type it into a Python `>>>` prompt. You can run it from any folder if you supply full paths to the script, input ISO, patch and output ISO.

Both patchers validate the source and output checksums, retain the clean source, and refuse to overwrite an existing output. Allow about 1.5 GB of free space for the new image.

## 3. Generate and host a room

Choose **one** provided YAML per MGTT player. Edit its `name` and settings, then generate your multiworld using Archipelago with this APWorld installed. Each player needs a unique slot name. The person generating needs every custom APWorld used by the room.

The Recommended, Balanced Bags and Full Features YAMLs are **alternatives**, not three required players. Use the resulting generated game to host a room. Installing a custom world locally does not automatically add it to a website's YAML-generation list.

## 4. Start playing

1. Stop Dolphin before changing memory cards. Back up existing saves.
2. For a new AP slot, use a dedicated fresh GameCube memory card or GCI-folder save environment. Do not delete/swap a card after booting; the loaded save is already in RAM.
3. Cold-boot the **new 1.1.0-patched ISO** in Dolphin. Do not load an old Dolphin savestate.
4. Open the MGTT client from Archipelago Launcher. Connect with the room's server/address, exact slot name and password if required.
5. Wait for both slot authentication and the game's connection/inventory messages. Keep the client running while playing.
6. Save and exit normally when possible. Use one gameplay client per slot. An additional PopTracker connection is fine.

The client connects to Dolphin through its memory interface; you do not enter the Archipelago server in Dolphin. Windows uses direct memory access by default. On macOS the client defaults to Dolphin's GDB interface at 127.0.0.1:55000; Dolphin must be configured to expose that local interface. Windows is the primary packaged launcher workflow; other platforms require the corresponding Dolphin and Python dependency setup.

### macOS GDB connection

With Dolphin closed, open the active Dolphin User folder's Config/Dolphin.ini.
In its existing [General] section add GDBPort = 55000 (or create that section
if missing). Start the patched game, then start the MGTT client. The game may
wait for that first connection before running. After a GDB disconnection,
stop and restart emulation before reconnecting. Keep the debug interface local;
do not forward its port to the internet.

If running the client from an Archipelago source checkout on Windows/Linux,
install mgtt/requirements.txt into that same Python environment. Do not install
dependencies into an unrelated Python and expect a frozen Windows launcher to
use them. The launcher-installed APWorld path and source-development path are
different setups.

## 5. Optional PopTracker

Install PopTracker 0.35.3 or newer. Put **MGTT-PopTracker-1.1.0.zip** in its packs folder and load it without extracting it. Click its AP connection button and use the same server and slot as the MGTT client.

The MGTT client publishes full inventory snapshots for startup/reconnect refresh. Choose the compact, per-character or global layout to match your preference. Manual tracker clicks only change your local display; they do not award checks in Archipelago.

## Updating a prerelease game

- Replace the APWorld and **repatch the clean ISO with 1.1.0**. RC1/RC2 use the same protocol number, but their ISO lacks this release's multiplayer auto-club fix.
- Public item/location IDs are retained. Existing rooms keep their generated options and locations; they do not gain new checks merely by replacing the client.
- Use a fresh room/save to experience the full release settings. Do not mix saves or savestates between slots.
- Old false checks cannot be retracted. Existing duplicate Advance Tour records are preserved rather than deleted automatically.
- The new durable mulligan ledger begins with this version; spending that an older client never recorded cannot be reconstructed.
- Keep the client's `mgtt-state` folder in the Archipelago user-data directory. It backs up pending mulligan spending and distance credit if a connection is interrupted.

## If something goes wrong

First check the APWorld version, patched ISO checksum, exact slot name, and whether Dolphin was cold-booted with the intended save. Keep both the Archipelago client log and any error message.

If a check is missed or incorrectly awarded, note the course, mode, golfer, human/CPU turn and what happened. If still near the event, run `/mgtt_diagnostics short-label` and `/mgtt_capture short-label`, wait for capture completion, and attach the outputs to your report. Do not upload an ISO or memory card. Captures contain game memory; share them privately for diagnosis, not as release assets.

If debug commands are enabled in the room's YAML, `/help` lists the available item/check tools. Server permissions can still affect cheat delivery. Turn debugging on before generation if your group wants that fallback.