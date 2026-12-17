# Kirby & The Amazing Mirror Setup Guide

## Required Software

- [Archipelago](https://github.com/ArchipelagoMW/Archipelago/releases). KirbyAM requires Archipelago 0.6.8 or later.
- A USA (`AGB-B8KE`) retail or Virtual Console, European (`AGB-B8KP`) retail or Virtual Console, or Japanese Rev 1 (`AGB-B8KJ`, rev 1) *Kirby & The Amazing Mirror* ROM. The Archipelago community cannot provide this.
- [BizHawk](https://tasvideos.org/BizHawk/ReleaseHistory) 2.7 or later
- Alternatively, standalone [mGBA](https://mgba.io/downloads.html) with scripting support; see the setup below.

### Configuring BizHawk

Once you have installed BizHawk, open `EmuHawk.exe` and change the following settings:

- If you're using BizHawk 2.7 or 2.8, go to `Config > Customize`. On the Advanced tab, switch the Lua Core from
`NLua+KopiLua` to `Lua+LuaInterface`, then restart EmuHawk. (If you're using BizHawk 2.9+, you can skip this step.)
- Under `Config > Customize`, check the "Run in background" option to prevent disconnecting from the client while you're
tabbed out of EmuHawk.
- Open a `.gba` file in EmuHawk and go to `Config > Controllers…` to configure your inputs. If you can't click
`Controllers…`, load any `.gba` ROM first.
- Consider clearing keybinds in `Config > Hotkeys…` if you don't intend to use them. Select the keybind and press Esc to
clear it.
- Kirby & The Amazing Mirror uses Bizhawks Message system to indicate items sent & received in addition to the Archipelago Bizhawk client. As a result of this we recommend increasing the amount of time these messages stay on screen for you to read to your preferred duration. This can be updated by going to Config > Messages within Bizhawk and changing the setting for "Messages fade after X seconds."

## Generating and Patching a Game

1. Create your options file (YAML).
2. Open `ArchipelagoLauncher.exe`. If someone else is generating the multiworld, continue to step 6.
3. As this is a custom world, you will need to generate the multiworld locally. To do this, place your YAML files in the `Players` folder.
4. Once this is done select open next to the `Generate` option within the Archipelago Launcher. This will open a terminal and take a few moments to generate the multiworld.
5. If there are no issues you'll see a new `.zip` file within the `output` folder of your Archipelago directory. You can take that file and upload it to [Archipelago](https://archipelago.gg/uploads) to host your world.
6. Your host will send you a link to your room; find your name and click the `Download Patch File` text in the same row. After the download is complete you should see your patch file will have the `.apkirbyam` file extension.
7. In the Archipelago Launcher, select the "Open Patch" option and select your patch file.
8. If this is your first time patching, you will be prompted to locate your vanilla ROM.
9. A patched `.gba` file will be created in the same place as the patch file.
10. On your first time opening a patch with BizHawk Client, you will also be asked to locate `EmuHawk.exe` in your BizHawk install.

At the title screen, choose File 1 to start or continue your game. Files 2 and 3 are disabled, but any saves in them are left intact.

If you're playing a single-player seed and you don't care about autotracking or hints, you can stop here, close the
client, and load the patched ROM in any emulator. However, for multiworlds and other Archipelago features, continue
below using your selected emulator and its connector.

### Choosing starting abilities

With **Ability Gating** on, **Random Starting Abilities** (`random_starting_abilities`) sets
how many distinct unlocks the seed gives you at random, not which ones. The default is 0.

- To guarantee a specific unlock at the start, list it in `start_inventory`.
- To put a specific unlock at a specific check, use `plando_items` with `from_pool: true`.
  The host must enable item plando.

The random draw skips both. Unlocks let Kirby use abilities after finding a source in-game;
they don't equip Kirby or change what enemies or statues grant.

## Checking Your Goal

After connecting your KirbyAM slot, enter `/goal` in the client to display the seed's victory condition.
A specifically configured area boss is named right away. For a randomly chosen area boss, `/goal` explains the objective without naming it and tells you that `/goal reveal` will show the spoiler. `/goal reveal` only displays the exact name in your client. If your current slot has not connected or lacks a valid target, the client does not reveal it.
This command only displays information; it does not change progress or report completion. It is also listed in `/help`.
If you want to avoid a random area-boss spoiler, don't inspect or share the local saved client log:
its troubleshooting details can identify the boss even before you use `/goal reveal`.

## Connecting to a Server

For a new room, use the same KirbyAM release for generation and for every Kirby player's
APWorld/client, and use the patch produced for each slot. A newer major release
does not support older seeds or ROM patches. To finish an older room, keep its
matching APWorld/client and patched ROM. To move to the current release, regenerate
the room and apply its new patch. If the client reports an incompatible seed, it
leaves emulator writes paused for that slot.

By default, opening a patch file will do steps 1-5 below for you automatically. Even so, keep them in your memory just
in case you have to close and reopen a window mid-game for some reason.

1. Kirby & The Amazing Mirror uses Archipelago's BizHawk Client. If the client isn't still open from when you patched your game,
you can re-open it from the launcher.
2. Ensure EmuHawk is running the patched ROM.
3. In EmuHawk, go to `Tools > Lua Console`. This window must stay open while playing.
4. In the Lua Console window, go to `Script > Open Script…`.
5. Navigate to your Archipelago install folder and open `data/lua/connector_bizhawk_generic.lua`.
6. The emulator and client will eventually connect to each other. The BizHawk Client window should indicate that it
connected and recognized Kirby & The Amazing Mirror.
7. To connect the client to the server, enter your room's address and port (e.g. `archipelago.gg:38281`) into the
top text field of the client and click Connect.

Healthy startup indicators:
- Lua Console prints `Client Connected`
- BizHawk Client recognizes Kirby & The Amazing Mirror without repeated disconnect spam.

First troubleshooting checks:
- Confirm BizHawk is running a Kirby & The Amazing Mirror USA (`AGB-B8KE`) retail or Virtual Console, European (`AGB-B8KP`) retail or Virtual Console, or Japanese Rev 1 (`AGB-B8KJ`, rev 1) GBA ROM before launching the connector.
- If the BizHawk Client says no handler was found, make sure you opened the patched KirbyAM ROM rather than the clean base ROM.
- If the Lua Console reports the wrong ROM/system, reload the correct ROM and rerun `connector_bizhawk_generic.lua`
- If the connector starts but the BizHawk Client does not attach, verify the Lua Console window remains open.

You should now be able to receive and send items. You'll need to do these steps every time you want to reconnect. Saved physical chest checks can recover when you reconnect. Save in-game before closing;
progress or asynchronous items not yet saved may require replay. Keep each seed/team/slot
on a fresh, isolated native save; do not share saves or savestates between seeds.


## Finding and sharing diagnostic logs

Reproduce the problem, note the time and what you expected, then look in the
`logs` directory under Archipelago’s writable installation or user-data folder.
Under the default user-data fallback on Linux, look in
`${XDG_DATA_HOME:-~/.local/share}/Archipelago/logs`; on macOS, look in
`~/Library/Application Support/Archipelago/logs`.

- **BizHawk:** open the latest `BizHawkClient_*.txt` from the session in question.
- **Standalone mGBA:** if you launched **KirbyAM mGBA Client**, open the latest
  `KirbyAMmGBAClient_*.txt`. If you used **BizHawk Client** with the mGBA
  connector instead, use `BizHawkClient_*.txt`.

The saved file includes routine KirbyAM diagnostics not shown in the live
client window. In a bug report, include your emulator version, OS, APWorld and
client versions, connector version, the steps to reproduce, and the relevant
log excerpt. Review the excerpt first: remove passwords, session tokens, private
server addresses or local paths, and any spoilers you don’t want to reveal.
Don’t attach ROMs or saves. For generation failures, include the seed and the
relevant options or a sanitized minimal YAML.

## Optional PopTracker

Use [BlameMateo's Kirby & The Amazing Mirror PopTracker pack](https://github.com/BlameMateo/Kirby-The-Amazing-Mirror-PopTracker)
for an optional map tracker with Archipelago autotracking. Download the pack from its
[releases page](https://github.com/BlameMateo/Kirby-The-Amazing-Mirror-PopTracker/releases)
and follow the maintained [installation and support instructions](https://github.com/BlameMateo/Kirby-The-Amazing-Mirror-PopTracker/blob/main/kirby_and_the_amazing_mirror/README.md).

After loading the pack in PopTracker, connect its Archipelago autotracker using your AP server's
address and port, your KirbyAM slot name, and the room password if required. Keep the game client
and emulator connector running as described above; the tracker does not replace them.

Check the pack's release notes and manifest for current requirements. At the time of writing,
pack v0.3.1 declares PopTracker 0.25.9 as its minimum and 0.36.0 as its target version; it does not
publish an APWorld version compatibility range. These declarations are not a guarantee that every
APWorld/pack combination has been tested. Because KirbyAM v1.0.0 standardized display names while
preserving numeric item and location IDs, check the pack's releases for v1.0.0 compatibility.
For tracker problems, use the pack's GitHub issues or the Kirby & The Amazing Mirror thread on the
Archipelago Discord, as directed by its README.

## Standalone mGBA

Standalone mGBA uses the same **Archipelago BizHawk Client** application through
the bundled connector. The integration was completed in
[#941](https://github.com/hasherwi/Archipelago-kirbyam/issues/941).
Real mGBA testing includes completed-save item delivery and reconnects in
[#1005](https://github.com/hasherwi/Archipelago-kirbyam/pull/1005), and mGBA 0.10.5
Vitality delivery and HUD updates in
[#953](https://github.com/hasherwi/Archipelago-kirbyam/issues/953).
These results cover the recorded versions and scenarios, not every platform,
configuration or GUI workflow. Follow the setup below and keep each seed's saves isolated.

1. Use mGBA 0.10.0 or newer **with Tools > Scripting**, Lua and built-in sockets.
2. Install the KirbyAM APWorld containing this integration and restart the
   Archipelago Launcher. Select **KirbyAM mGBA Client**. This is an opt-in Launcher
   component; opening `.apkirbyam` through the existing Open Patch association
   still uses the unchanged BizHawk workflow.
3. In the patch picker, select your `.apkirbyam`, or cancel to connect without
   patching. From a source checkout you can instead run
   `python -m worlds.kirbyam.mgba_launcher path/to/seed.apkirbyam`.
   From the Launcher CLI use
   `ArchipelagoLauncher "KirbyAM mGBA Client" -- path/to/seed.apkirbyam`.
   The Kirby-specific launcher validates and patches the ROM, then displays its path in the client window (or console with `--nogui`).
   It does not launch an emulator or change global emulator settings.
4. The launcher exports its bundled Lua adapter and MIT notices alongside AP's
   existing `base64.lua` and `json.lua`, and displays the exported script path in the same place.
   The default directory is `kirbyam/mgba-connector-<bundle ID>` under Archipelago's user-data
   location (which can be its writable installation directory). To choose a
   directory, pass `--connector-dir path/to/connector` to the world launcher.
   When the bundle changes, load the new script shown in the client log. Old
   exports are kept. A custom directory with different files still needs a new
   destination. The adapter is bundled inside the APWorld, so no shared AP source
   edits or global `rom_start` changes are needed. See
   [connector provenance and license](https://github.com/hasherwi/Archipelago-kirbyam/blob/main/worlds/kirbyam/mgba/README.md).
5. Put the patched ROM in a fresh directory unique to this seed/team/slot. Configure
   mGBA's save/state directory there; do not reuse player saves or states from another
   seed. Verify the save destination before playing.
6. Open the patched `.gba` in mGBA. In **Tools > Scripting**, use
   **File > Load script** to load the exported `connector_bizhawkclient_mgba.lua`
   at the path shown by the client or console. These local paths are not written to the saved logs.
7. Keep the scripting window and game running. Look for the connector's loopback
   listening message and `Connected (mGBA protocol 1)`, followed by Kirby ROM
   validation in the client. Connect the client to the AP room normally.

Only run one mGBA connector at a time; close competing BizHawk connectors too.
The world launcher announces mGBA mode. Shared transport messages still use the
name BizHawk; protocol 1 cannot independently identify the emulator.

### Known limitation: mGBA notification display

The bundled mGBA adapter displays item notices as plain text in the
**Archipelago Connector** panel in **Tools > Scripting**, not over the game image.
Keep that scripting panel visible to see these notices while playing. This path
has no item colors, icons, configurable screen position or timed fade, and does
not provide the same in-game OSD behavior as the BizHawk connector.

Normal AP server messages still appear separately in the Archipelago client/log.
That log is not a guaranteed replay of a missing item-delivery notice. This is a
limitation of this integration, not a claim about every mGBA version or its possible
overlay capabilities. Automated coverage verifies the text-print call; the gameplay
results linked above do not establish visual acceptance of this notification panel
or every launcher/export GUI workflow.

### mGBA troubleshooting

If `base64`/`json` cannot be found, check the three Lua files are together. A missing
Scripting menu means the build lacks the required interface. A version mismatch
means the wrong connector was loaded. Wrong ROM/patch metadata errors require the
correct freshly patched USA, European, or Japanese Rev 1 ROM. If disconnected, unpause emulation, close the old
script/client connection, then reload the script and reconnect. Do not open router
ports: the emulator interface is local only, on 127.0.0.1 ports 43055–43059.

The developer acceptance checklist covers item receipt, physical checks, reconnects,
File 1 play and isolation from disabled Files 2 and 3, and Dark Mind/credits goal
reporting.