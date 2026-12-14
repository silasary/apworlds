# Megabyte Punch Setup Guide

## Requirements

- Megabyte Punch (Steam, Windows)
- Archipelago 0.6.8 or newer
- [BepInEx 5.4.23.5 (x86)](https://github.com/BepInEx/BepInEx/releases/tag/v5.4.23.5): `BepInEx_win_x86_5.4.23.5.zip`
- .NET Framework 3.5 enabled in Windows Features (BepInEx needs its `System.Core.dll`; most systems already have it)
- From the Megabyte Punch Archipelago release: `megabyte_punch.apworld` and `MegabytePunchAP-<version>.zip`

## Installation

1. Double-click `megabyte_punch.apworld`, or put it into your Archipelago `custom_worlds` folder.
2. Close the game and extract `BepInEx_win_x86_5.4.23.5.zip` into the game folder (next to `MegabytePunch.exe`).
3. Extract the mod zip anywhere, then right-click `install.ps1` and choose *Run with PowerShell* (pass
   `-GameDir "<path>"` if the game is not in `C:\Program Files (x86)\Steam\steamapps\common\MegabytePunch`).
   It checks for BepInEx, applies the settings this Unity 4.2 game needs and copies the Archipelago plugin. Game files
   are not modified.
4. `uninstall.ps1` removes the plugin again (BepInEx and your Archipelago saves are kept).

The mod keeps Archipelago saves in `ap_saves/` in the game folder (one per seed and slot) and never reads or
writes your normal save or your Steam Cloud save.

## Playing

1. Open the Archipelago Launcher and start **Megabyte Punch Client**. Connect it to the server
   (or launch it from an `archipelago://Name:password@host:port` link).
2. Start Megabyte Punch. Adventure is blocked until the client links up; on the title screen a status box in the
   top-right explains what is missing. In game, hold **F1** to show the status box.
3. Choose Adventure. A new slot starts the intro like a new game.

## Troubleshooting

- If Windows refuses to run `install.ps1`, unblock the zip (right-click, *Properties*, *Unblock*) and extract it again.
- `BepInEx\LogOutput.log` should contain `[AP] all 26/26 hooks applied`.
- Mod messages are in `MegabytePunch_Data\output_log.txt` (lines starting with `[AP]`).