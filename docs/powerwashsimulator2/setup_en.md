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

## Notes

- This is an early proof-of-concept release.
- Jobs are unlocked by Archipelago items. Clean jobs to send checks.
- DLC job categories (Adventure Time / Star Wars) require the corresponding DLC.
- If you encounter issues, include your MelonLoader log when reporting bugs.