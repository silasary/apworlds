# Shogun Showdown Setup Guide

## Required Software

- [Shogun Showdown](https://store.steampowered.com/app/2084000/Shogun_Showdown/) (Steam / PC)
- [BepInEx 5.x (win_x64)](https://github.com/BepInEx/BepInEx/releases) installed in your *Shogun Showdown* directory
- **ShogunShowdown.Archipelago** plugin (`ShogunShowdown.Archipelago.dll` + `Archipelago.MultiClient.Net.dll`)

## Installation

1. Extract **BepInEx 5 (x64)** into your *Shogun Showdown* game folder (where `ShogunShowdown.exe` is located) and run the game once so BepInEx creates `BepInEx/plugins/`.
2. Copy `ShogunShowdown.Archipelago.dll` and `Archipelago.MultiClient.Net.dll` into `BepInEx/plugins/ShogunShowdown.Archipelago/`.
3. *(Optional)* If launching `ShogunShowdown.exe` directly outside Steam causes the BepInEx console to close on startup, launch via Steam's **Play** button or create `steam_appid.txt` containing `2084000` next to `ShogunShowdown.exe`.

## Connecting to a Multiworld

1. Launch *Shogun Showdown* and press any key on the title screen.
2. Select **Archipelago** from the starting menu.
3. Click **Host**, **Port**, **Slot**, and **Password** to edit your connection details (press `Enter` or `Esc` when done typing each field), then select **Connect**.
4. Once connected, your game automatically switches to an isolated AP save (`AP_<seed>_<slot>_SaveData.dat`), leaving your vanilla save untouched.

### Saves & Async Runs

- **Host/Port changes are safe:** AP saves are keyed by **Seed + Slot** (not server host or port). If an async room sleeps and resumes on a new port/host, connecting with the same slot name will automatically load your existing AP save and resync checks/items.
- **Auto-reconnect:** Unexpected connection drops automatically retry in the background without resetting your active AP profile.
- **Storage & cleanup:** All `(Seed, Slot)` save profiles are kept indefinitely in Shogun Showdown's save folder (`Application.persistentDataPath`, typically `%USERPROFILE%\AppData\LocalLow\Roboatino\Shogun Showdown` on Windows). Each profile is only a few tens of KB (`AP_<seed>_<slot>_SaveData.dat`, `_RunSaveData.dat`, and `_ApState.json`) and can be deleted manually at any time.

## In-Game Features

- **`F9`:** Expand or collapse the draggable Archipelago chat & activity feed (supports sending chat messages and `!hint` commands).
- **AP Delivery Queue HUD:** Shows the next queued trap and reward along with the exact turns remaining until each triggers.
- **Custom Shop Sprites *(optional)*:** Place `.png` icons in `BepInEx/plugins/ShogunShowdown.Archipelago/sprites/` (`<game>/<item>.png`, `<item>.png`, `<classification>.png`, or `<game>/default.png`) to customize icons for other games' items.