# ZALiA Multiworld Setup Guide

## What you need

- To play: the ZALiA client from the [releases page](https://github.com/randomcodegen/ZALiA_ap/releases).
  Archipelago is built in, so you don't need an emulator, a ROM or the Archipelago text client.
- To generate: Archipelago 0.6.6 or newer and the matching `zalia.apworld`.

## Generate

1. Copy `zalia.apworld` into the `custom_worlds` folder next to the Archipelago Launcher.
2. Restart the Launcher and click "Generate Template Options".
3. Copy `Players/Templates/ZALiA.yaml` into the `Players` folder and edit it.
4. Generate the multiworld.

The game only accepts seeds made with the matching APWorld version.

## Play

1. Unzip the client into any folder you can write to and run ZALiA.
2. Press **F1** to open the console and enter:
   ```
   /server host:port
   /slot YourName
   /password YourPassword    (only if the room has one)
   /connect
   ```
3. Start a new save. Your seed's settings apply automatically.

The game remembers the server and slot in `%LOCALAPPDATA%\ZALiA\ap_config.ini` and reconnects on its own next time.  
It never saves the password, so enter `/password` and `/connect` again for rooms that have one.  
After a reconnect, it restores the checks you already made.

## Console

- **F1** opens and closes the console. `/help` lists every command.
- Plain text is chat. `!hint` and other `!` commands go to the server.
- `/status` shows the connection, `/disconnect` stops it.
- **F7** (or `/markers`) toggles the overworld check markers.

## Updating

- Replace the game files. Your saves in `%LOCALAPPDATA%\ZALiA` stay.
- Whoever generates should replace `zalia.apworld` before making new rooms.
- A new client can't play seeds from an old APWorld.

## Troubleshooting

| Problem | Fix |
|---|---|
| The connection fails | Check the address and port with `/status`, then `/connect` again. |
| The slot is refused | Check the slot name and the room password. |
| "Restart the game before changing server or slot" | A save is loaded. Restart, change `/server` or `/slot`, then `/connect`. |
| The game says the APWorld is too old | Generate a new multiworld with the current `zalia.apworld`, or use an older client. |