# Installing DOOM: The Dark Ages Archipelago

You need DOOM: The Dark Ages on Steam, [Archipelago](https://github.com/ArchipelagoMW/Archipelago/releases),
the [Atlan Mod Loader](https://github.com/FlavorfulGecko5/EntityAtlan/releases/tag/ModLoader) and this
mod's release ZIP. Close the game before installing.

## Install

1. Double-click `doom_the_dark_ages.apworld` to add the game to Archipelago.
2. Extract the Atlan Mod Loader into the game folder (the one with `DOOMTheDarkAges.exe`).
3. Copy `mods`, `winmm.dll`, `catalog.json`, `StageLogo.exe`, `ArchipelagoLogo.lwo`,
   `Apply Mods.cmd` and `ModLoaderSettings.txt` into the game folder.
   When updating, replace the entire `mods/TheDarkArchipelago`
   folder. If you have your own Atlan Mod Manager settings, keep them and set
   `:NOLAUNCH=1` in `ModLoaderSettings.txt`.
4. Close DOOM and run `Apply Mods.cmd` from the game folder. It runs Atlan with
   `--nolaunch`, then runs `StageLogo.exe` to install and verify the 3D pickup
   in the new archives. Keep `ArchipelagoLogo.lwo` beside the executable.
   Run this script every time you apply mods. You don't need Python.

On Linux, also set the game's Steam launch options to `WINEDLLOVERRIDES="winmm=n,b" %command%`.

## Play

1. In the Archipelago Launcher, open **DOOM The Dark Ages Client**. Connect to your
   server and enter your slot name and room password if prompted.
2. Start the game in Steam. You can also type `/launch` in the client.
   Keep the client open for chat and hints.
3. Open **Campaign**. Select the Archipelago slot and choose your difficulty.
   Maykr links the save to your room automatically. Use **Continue** or
   **Chapter Select** on the same slot when you return.
4. After you finish a chapter, continue from the end screen or pick an open chapter in
   **Chapter Select**. The first time you pick a chapter there, your saved chapter loads
   for a few seconds before the one you picked.

If you start the game first, connect the client and reopen **Campaign** when
Maykr confirms the connection. To switch rooms, connect the client to the other room
and restart the game.
Only one client can link to Maykr. Close the other client and reconnect if needed.

Each room has its own save, and **Campaign** shows only the one for the connected room.
Your regular campaign saves stay hidden while you play and come back when you remove
the mod. Deleting a save in the game is permanent. Your Archipelago progress cannot restore the game save.
Back up the save and `%LOCALAPPDATA%\TheDarkArchipelago\campaigns` together.
If Maykr reports a missing `campaign.json`, restore the matching history before playing.

## Updating

Finish your current rooms first. Each room only works with the version that generated it.
If you connect to a room from another version, Maykr tells you which ZIP to install.
Your save stays as it was.

To update, install the new `doom_the_dark_ages.apworld`, copy the files from the new ZIP
and run `Apply Mods.cmd` again. Then generate a new room.

## Uninstall

Remove `mods/TheDarkArchipelago`, `winmm.dll`, `catalog.json`, `StageLogo.exe`,
`ArchipelagoLogo.lwo` and `Apply Mods.cmd`.
Remove `ModLoaderSettings.txt` if you copied it from the release.
Restore your Atlan settings and verify the game files in Steam.

## Problems

If the pickup check fails, keep DOOM closed. A missing or stale archive means
Atlan didn't rebuild all three files. Check `modloader_log.txt` for missing
or disabled assets, then run `Apply Mods.cmd` again. Steam file verification
restores the original archive references and mask.

If the game never connects, check `%LOCALAPPDATA%\TheDarkArchipelago\maykr.log`
in your Windows or Proton profile. Look for `Connected. Campaign history verified.`
If the log is missing, check the location of `winmm.dll` and the launch option on Linux.
When [reporting a problem](https://github.com/snowzzrra/TheDarkArchipelago/issues/new/choose),
include the relevant lines from `maykr.log` and `modloader_log.txt`. Keep files in
`TheDarkArchipelago` private.