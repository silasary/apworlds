# Xenoblade Chronicles - Setup

## Required Software

 - [Archipelago](https://github.com/ArchipelagoMW/Archipelago/releases) `>= 0.6.8`
 - [Xenoblade Chronicles Archipelago](https://github.com/WillBAnders/XenobladeChroniclesArchipelago/releases)
   `.apworld`, latest release recommended
   - See [Archipelago's guide](https://archipelago.gg/tutorial/Archipelago/setup_en#playing-with-custom-worlds) for
     installing custom worlds.
 - [Dolphin Emulator](https://dolphin-emu.org/download/), tested with `2609b`
   - See [Dolphin's Xenoblade Chronicles page](https://wiki.dolphin-emu.org/index.php?title=Xenoblade_Chronicles) for
     game-specific information and known issues/fixes.
   - [Xenoblade Chronicles HD Texture Pack](https://forums.dolphin-emu.org/Thread-xenoblade-chronicles-hd-texture-pack-v8-52-august-21-2018)
     (also linked in Dolphin's page) is tested and highly recommended.
   - **WARNING**: Gecko Codes are **not** supported; the memory space Gecko uses is required for the Archipelago patch.
 - A Xenoblade Chronicles (Wii) USA/EN `.iso`/`.rvz` file (Game ID `SX4E01`).
   - See [Dolphin's guide](https://dolphin-emu.org/docs/guides/ripping-games/) for obtaining these files from disc.

## Riivolution Patch Installation

 1. Identify Dolphin's Riivolution folder path:
    1. In Dolphin, right-click the game and select `Start with Riivolution Patches...`.
    2. Select `Open Riivolution XML...` to view Dolphin's Riivolution folder.
    3. Copy the folder path to use in `/xc patch <riivolution_path>`.
 2. Install the patch through the client:
    1. Open `Xenoblade Chronicles Client` in `Archipelago Launcher` (server connection not required).
    2. Run `/xc patch <riivolution_path>` with the Riivolution path identified above.
       - Future runs of `/xc patch` will use the last provided path (saved in `host.yaml` game settings).
 3. Restart the game **with Riivolution Patches enabled**:
    1. In Dolphin, right-click the game and select `Start with Riivolution Patches...`.
    2. Verify that the `Xenoblade Chronicles Archipelago.xml` patch is listed and `Enabled`.
    3. Select `Start`, or `Save as Preset...` to save a Game Mod preset that can be launched directly.
 4. Verify the client shows `Dolphin connected successfully.`.
    - The client will refuse to connect if the Game ID and Patch do not match the expected values.

## Client Usage/Connection

For instructions on generating/hosting a game, see [Archipelago's guide](https://archipelago.gg/tutorial/Archipelago/setup_en#generating-a-game).
Game-specific YAML options are fully documented in the player config file (see also [Overview](en_Xenoblade%20Chronicles.md)).

 1. Open the client and ensure it connects to the game - see [Riivolution Patch Installation](#riivolution-patch-installation).
    - The client is _fail-open_, meaning that the client does not lock any behavior until the server is connected and
      received items are available. It is recommended to stay connected to the client/server to ensure locks are active.
    - After idling, the client may lose access to MEM2 game data tables (dolphin-memory-engine bug). If this occurs, the
      client will report an error and refuse to reconnect until the game is saved and restarted.
 2. Connect to the server via Archipelago's client connect UI or `/connect`.
    - Notices for received items are displayed in-game, but sent items and other messages are only in the client.
 3. Start a new game or load a save _for that server_.
    - The client stores a persistent index of items received on the save to prevent duplicates. Loading saves will give
      only items that have not been received, so switching between old/new saves _for the same server_ is supported. In
      other words, reloading saves made from the same "game" is fine but do not load saves from other servers.
    - Dolphin's `Export Wii Save` option (right-click the game, not a preset) can be used to maintain additional saves.
 4. View client commands/documentation with `/xc [subcommand] --help/-h`, e.g. `/xc --help` or `/xc patch -h`.
    - The client also supports debug commands separately with `/xcdebug` - **use at your own risk**.