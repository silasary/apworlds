# Phantom Blade Zero Setup Guide

1. Copy `phantom_blade_zero.apworld` into the `custom_worlds` folder of your Archipelago install.
2. Fill in the YAML, put it in `Players/` and generate.
3. Install the UE4SS mod `PBZArchipelago` (folder with `enabled.txt`, `Scripts/` and `bridge/`).
4. Copy `PBZClient.py` into the Archipelago folder and run
   `python PBZClient.py --dir "<path to PBZArchipelago/bridge>"`, then connect to the server.
5. Start a NEW game for each slot: checks are detected from the save file.
   Press F8 in game (or type `/goal` in the client) to report the end of the game.