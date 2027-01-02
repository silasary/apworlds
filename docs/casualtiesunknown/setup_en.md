# Casualties: Unknown Archipelago

## Required Software

- A v1.1.0 copy of Casualties: Unknown from [Steam](https://store.steampowered.com/app/4576490/Casualties_Unknown/) (latest release)
- The [latest client mod release](https://github.com/Nichologeam/CUAP/releases) for Casualties: Archipelago

*To use this mod on the Itch.io version, use mod version v0.8.0 on the Itch.io branch. Keep in mind that the Itch.io version of Casualties: Unknown is no longer receiving mod updates.*

*To use this mod on the Steam Demo version, use mod version v0.12.3 on the Steam Demo branch. Keep in mind that the Steam Demo version of Casualties: Unknown is no longer receiving mod updates.*

## Configuring your YAML file

### What is a YAML file and why do I need one?

Your YAML file contains a set of configuration options which provide the generator with information about how it should
generate your game. Each player of a multiworld will provide their own YAML file. This setup allows each player to enjoy
an experience customized for their taste, and different players in the same multiworld can all have different options.

### Where do I get a YAML file?

You can customize your options by visiting the [Casualties: Unknown Options Page](/games/Casualties%20Unknown/player-options).

### Installing the mod
1. Download BepInEx v5.4.23.6 from its [Github Page](https://github.com/BepInEx/BepInEx/releases/tag/v5.4.23.6)
2. Extract the zip folder into the game's directory
    - If done correctly, a BepInEx folder should appear
3. Launch Casualties Unknown once to configure BepInEx
    - If done correctly, a Plugins folder should appear in the BepInEx folder
4. Download and install the client mod by extracting the CUAPClientModx.x.x.zip folder into the newly created Plugins folder
	- If done correctly, a CUAP folder should appear (not CUAPClientModx.x.x)

**Note**: This mod doesn't work on some hardware configurations with default BepInEx settings. I do not know the reason for this, but there is a workaround.
Open `BepInEx/config/bepinex.cfg` and scroll down to the bottom. Change the Type setting in the `Preloader.Entrypoint` section to "MonoBehaviour". Make sure you include the U.
<img width="1315" height="432" alt="740090776-708b2871-ffda-42a3-99a9-8d7fd3fb5812" src="https://github.com/user-attachments/assets/02d97088-14a1-413f-8505-50f9058a5f87" />

### Connecting to an Archipelago Server

1. Get the world's connection information. If you are hosting on archipelago.gg, this is directly above the playerlist, in the format of `/connect archipelago.gg:xxxxx`
2. Open Casualties: Unknown. An Archipelago GUI should show up on the right side
3. Enter the connection info as shown:
      - The top textbox is the server IP, which is that `archipelago.gg:xxxxx` on the connection page. If the server is hosted on your own PC, this is `localhost`
      - The middle textbox is your slot name. This is the name inside your .yaml file
      - The bottom textbox is the server's password
4. Upon connecting, the game's console (assigned to ~ on QWERTY keyboards) can be used as a text client.
5. If anything goes wrong while playing, please let me know. You can contact me...
	- In the Archipelago Discord in the Casualties: Unknown thread in #custom-games
	- In the Target Planet Discord in the Casualties: Archipelago (Multiworld Randomizer) thread in #cu-modding
    - In the Casualties Unknown Modding Community Discord in the Casualties: Archipelago (Multiworld Randomizer) thread in #public-creations