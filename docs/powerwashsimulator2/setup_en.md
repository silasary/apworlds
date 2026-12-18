# PowerWash Simulator 2 Setup Guide

## Required Software

- [PowerWash Simulator 2](https://store.steampowered.com/app/2968420/PowerWash_Simulator_2/) (Steam)
- [MelonLoader](https://github.com/LavaGang/MelonLoader/releases/latest) for PowerWash Simulator 2
- The PowerwashSim2AP mod release (DLLs): <https://git.dreamly.ca/bennydreamly/PWS2AP/releases/latest>
- The PowerwashSim2AP `.apworld` (from the same release, or the `apworld/powerwashsimulator2/` folder)

## Optional Software

- [Archipelago](https://github.com/ArchipelagoMW/Archipelago/releases/latest) (for generating locally / hosting)

## Installing the Mod

1. Install MelonLoader for PowerWash Simulator 2.
2. Launch the game once, then close it. This lets MelonLoader finish setup and generate the IL2CPP assemblies.
3. Download the latest release from <https://git.dreamly.ca/bennydreamly/PWS2AP/releases/latest>.
4. Copy `PowerwashSim2AP.dll` into your game's `Mods/` folder.
   - Example: `PowerWash Simulator 2/Mods/PowerwashSim2AP.dll`
5. Copy `Archipelago.MultiClient.Net.dll` into your game's `UserLibs/` folder.
   - Example: `PowerWash Simulator 2/UserLibs/Archipelago.MultiClient.Net.dll`
6. Launch the game.

If the mod loaded correctly, you should see a PowerwashSim2AP window/panel in-game (and a small `PWS2AP` button when hidden).

## Configuring and Connecting

The mod reads connection settings from MelonPreferences:

- `PowerWash Simulator 2/UserData/MelonPreferences.cfg` (`[PowerwashSim2AP]` section)

Example:

```ini
[PowerwashSim2AP]
host = "archipelago.gg"
port = 38281
slot = "Player1"
password = ""
auto_connect = false
dump_data = false
```

To connect in-game:

1. Press **F8** to show/hide the AP panel (or use the on-screen `PWS2AP` / `Hide` buttons).
2. Edit `UserData/MelonPreferences.cfg` with your server/slot details.
3. In the AP panel, click **Reload Prefs**, then **Connect**.

You can also enable `auto_connect` to have the mod connect automatically on launch.

## Generating a Game

1. Place `powerwashsimulator2.apworld` in your Archipelago `custom_worlds/` folder (or place the `powerwashsimulator2` world folder in `worlds/`).
2. Open the Archipelago Launcher.
3. Click **Generate Template Options** to create a template YAML for PowerWash Simulator 2.
4. Edit the YAML to your liking.
5. Generate the game.

### Shop Checks

Enable `shop_checks` in the YAML to make washer equipment bought in the in-game shop into checks.
The multiworld then also contains `Shop Credit` items (each worth $1,000); the mod shows your balance in the
F8 panel and lets you buy equipment with it instead of your own credits, including equipment your save
already owns. Notes:

- **Save safety:** by default the mod plays on a dedicated save slot (`ap_save_slot`, default `9`), so
  your normal save (slot 0) is never written and you do not need a completed save — shop purchases
  unlock in the AP slot. Only if you set `ap_save_slot = 0`: use a save that has finished the game and
  owns every shop item, because buying an unowned item unlocks it in that save permanently.
- Not for multiplayer sessions.
- Equipment must be bought cheapest first; nozzles and extensions also need their washer.
- Free equipment, equipment unlocked by default, cosmetics and furniture are not shop checks.
- DLC equipment you do not own cannot be bought; exclude such checks with `exclude_locations`.

### Shop Equipment Shuffle

Enable `shop_equipment_shuffle` to shuffle washer equipment (washers, nozzles, extensions — minus the
free defaults) into the multiworld as `"{item} Unlock"` items. You start with the default washer set
and can only select other equipment once its unlock item arrives from Archipelago.

- Works with or without `shop_checks`; buying equipment in the shop still sends its Shop Check when
  Shop Checks is enabled, but buying never makes equipment usable — only the unlock item does.
- The F8 panel shows how much of the shuffled equipment is usable.
- **No logic yet**: the generator does not know which jobs need which equipment, so you may be expected
  to wash an entire level with the basic powerwasher and its default nozzle and extension.
- Combine with the dedicated `ap_save_slot` so locking never touches your normal save.

## Notes

- This is an early proof-of-concept release.
- Jobs are unlocked by Archipelago items. Clean jobs to send checks.
- DLC job categories (Adventure Time / Star Wars) require the corresponding DLC.
- If you encounter issues, include your MelonLoader log when reporting bugs.