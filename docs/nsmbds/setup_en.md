# New Super Mario Bros. DS Archipelago Setup Guide

## Requirements

- Archipelago Client (tested with 0.6.7 and newer)
- BizHawk Emulator **2.11.1 or newer** (Older version don't work)
- An unmodified USA copy of New Super Mario Bros. DS as an `.nds` file (the **ROM**)
- The NSMBDS `.apworld` file from the [latest release](https://github.com/Lemix028/Archipelago-NewSuperMarioBrosDS/releases/latest)

The `.apworld` file includes the NSMBDS Client and the tools needed to prepare
and connect your game. You need to get BizHawk and the original game ROM.

## What are patching and the Lua runtime?

- **Patching** prepares your game for Archipelago. It uses your original ROM
  and an `.apnsmbds` patch file to create a new `.nds` file for your randomized
  game. This new file is the one you play.
- **The Lua runtime** is a small script that runs in BizHawk while you play.
  It lets the NSMBDS Client track your progress and add the items you receive
  from Archipelago to your game.
  The client sets it up for you. You do not need to install Lua separately
  or know how it works.

## Installation and seed generation

A **seed** is a randomized game created from your chosen settings. Your
**YAML** file is the text file containing your player name and those settings.

If your room host has already given you your player's `.apnsmbds` file,
complete step 1, then skip to step 5.

1. **Install the APWorld.** Open `nsmbds.apworld` with Archipelago and approve
   the installation. You can also copy it into the `custom_worlds` folder
   inside your Archipelago folder. Restart Archipelago afterward.

2. **Create a settings file.** Open the Archipelago Launcher
   (`ArchipelagoLauncher.exe`) and select **Generate Template Options**.
   This creates an NSMBDS YAML file with the available game settings.

3. **Choose your settings.** Open the NSMBDS YAML file in a text editor,
   enter your player name under `name`, and choose your game options.
   Save the file in the `Players` folder inside your Archipelago folder.

4. **Generate the game.** Select **Generate** in the Archipelago Launcher
   or run `ArchipelagoGenerate.exe`. The output includes an `.archipelago`
   file for hosting the room and an `.apnsmbds` patch file for your player.
   You will use the patch file in the next step.

## Patch the ROM

5. In the Archipelago Launcher, select **Open Patch**. Open your player's
   `.apnsmbds` file. When asked, select your unmodified USA `.nds` ROM.
   Archipelago checks that it is the correct ROM and prepares your game.

6. A new `.nds` file appears in the same folder as the `.apnsmbds` file,
   with the same name except for the file extension. **Always use this new
   `.nds` file to play Archipelago.** The original ROM will not work.

## Launch and connect

7. Open **NSMBDS Client** from the Archipelago Launcher and switch to the
   **Launch Game** tab. Select:

   - `EmuHawk.exe` from your BizHawk folder;
   - the new `.nds` file created in step 6.

   The client sets up and selects the Lua script automatically. You can
   check its status and file path under **Lua Runtime** in the same tab.

8. Click **Launch NSMBDS**. BizHawk opens your game and starts the Lua script.
   Once this works, you can enable
   **Automatically launch when the NSMBDS Client starts** at the bottom of the
   tab to open the game automatically next time.

   **Important:** Keep the BizHawk **Lua Console** window open while playing.
   You can minimize it, but closing it stops the script and disconnects the
   game from the client.

9. In the NSMBDS Client, switch to the **Archipelago** tab. Enter the server
   address for your room and click **Connect**. When asked for a slot name,
   enter the player name from your YAML file. Enter the room password if
   there is one. If someone else is hosting, they can give you these details.
   You can connect and enter your slot name before launching BizHawk.

10. Wait for the client to connect to both BizHawk and the Archipelago server.
    The **Emulator Feed** (the messages shown in BizHawk) should display:

    ```text
    NSMBDS Client connected to BizHawk.
    NSMBDS Client connected to the Archipelago server.
    ```

    Then load or create an in-game save. You can change how the Emulator Feed
    looks and how long messages stay visible in the client's **Settings** tab.

    **Have fun playing!**

## Optional: Start BizHawk manually

The **Launch Game** tab handles this for you. If you prefer to start BizHawk
yourself, follow these steps:

1. Start `EmuHawk.exe`.
2. Open the patched `.nds` file from step 6 above.
3. Open **Tools > Lua Console** in BizHawk.
4. In the Lua Console, select **Script > Open Script** and open
   `nsmbds_bizhawk_bootstrap.lua`. The usual Windows path is:

   ```text
   C:\ProgramData\Archipelago\nsmbds\lua\nsmbds_bizhawk_bootstrap.lua
   ```

   If you cannot find it, open the NSMBDS Client's **Launch Game** tab once.
   This sets up the Lua files and shows the exact path under **Lua Runtime**.

5. Leave the Lua Console open with the script running. Open **NSMBDS Client**
   and connect to your room using your player name, as described in step 9 above.

## Reporting a problem

In the NSMBDS Client's **Archipelago** tab, type `/nsmbds_diag full` into the
text box and press Enter. This shows details about your connections, your
game, and which items and checks have been recorded.
Copy this output into your bug report, along with any error message and a
short description of what you did before the problem happened.
Use `/nsmbds_diag short` for a shorter overview.

If more detail is needed, enter `/nsmbds_debug on`, then repeat the steps that
caused the problem. The log file is saved in the `logs` folder inside your
Archipelago folder, with a name like `NsmbdsClient_xxxx.txt`.

## Check that you have the correct ROM

Archipelago automatically checks your original ROM when you patch it. To
check it yourself beforehand, open PowerShell in the folder containing your
ROM and run this command. Replace the filename if yours is different:

```powershell
Get-FileHash -LiteralPath "New Super Mario Bros. (USA).nds" -Algorithm MD5
```

The value in the `Hash` column must be `A2DDBA012E5C3C2096D0BE57CC273BE5`.
This is the file's MD5 hash, a fingerprint used to identify the correct USA ROM.