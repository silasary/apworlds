# Islands of Insight — Archipelago Setup Guide

## Required software

- Islands of Insight installed on Windows (64-bit).
- Archipelago 0.6.8.
- Islands of Insight APWorld (alpha 0.0.1).

No separate Python, Cheat Engine, NASM, or Keystone installation is required when using the supported standalone distribution.

## 1. Install the APWorld

1. Download the `islands_of_insight.apworld` file from the project's release page.
2. Open your Archipelago installation directory.
3. Place the `.apworld` file in the `custom_worlds` directory.
4. Restart the Archipelago Launcher if it is already running.
5. Verify that the Islands of Insight Client is available in the Launcher.

## 2. Configure your YAML file

Create a player YAML configuration for Islands of Insight.

The main game-specific option is `mirabilis_goal`, which determines how many Archipelago Mirabilis you must receive to complete your game.

The default value is 30. Supported values range from 1 to 34.

Send your YAML configuration to your multiworld host.

## 3. Prepare your game

Before starting your Archipelago session:

- Back up your existing Islands of Insight save.
- Use a dedicated offline save for your Archipelago playthrough.
- Do not reuse a save from a previous Archipelago session.

Do not delete or reset your save during an active multiworld session.

## 4. Start your Archipelago session

1. Open the Archipelago Launcher.
2. Launch the Islands of Insight Client.
3. Enter the Archipelago server address and your player name.
4. Enter the server password if required.
5. Connect to the server.
6. Launch Islands of Insight and load your offline save.
7. Confirm in the client that your save has been loaded.
8. Verify that the client displays the READY status.

You can now start playing.

## 5. Playing Islands of Insight with Archipelago

Naturally collected Mirabilis are converted into Archipelago location checks.

Mirabilis received from Archipelago contribute to your in-game progression.

Items received before the client is READY are queued until the game is ready to receive them.

Other puzzle rewards remain unchanged.

## 6. Completing your game

Your Archipelago goal is completed when the configured number of Archipelago Mirabilis has been successfully delivered.

Naturally collected Mirabilis do not directly contribute to this victory condition.

The client automatically reports goal completion to the Archipelago server.

## 7. Resuming a session

To resume an existing session:

1. Launch the Islands of Insight Client.
2. Reconnect using the same server and player slot.
3. Launch Islands of Insight.
4. Load the same offline save.
5. Confirm that your save has been loaded.
6. Wait until the client displays READY.

The client retains its local progression and synchronizes with the Archipelago server.

Do not delete the client's persistent data during an active session.

## 8. Troubleshooting

### The client is missing from the Launcher

Verify that the APWorld is installed in the `custom_worlds` directory and restart the Launcher.

### The client cannot connect

Verify the server address, port, player name, and password.

### The client is not READY

Make sure Islands of Insight is running and your offline save is fully loaded. Confirm the save-loaded status in the client.

### Received items are not appearing in the game

Verify that the client is connected and displays READY.

If the client reports an error, preserve your save and client data before attempting to resolve the issue.

### Progression is blocked

The alpha does not include a complete progression logic model.

Some generated multiworlds may require manual coordination between players or assistance from the multiworld host.

## 9. Alpha limitations

- Windows x64 only.
- Offline saves only.
- Manual save-loaded confirmation is required.
- One persistent session at a time.
- 34 Mirabilis-based location checks.
- No individual puzzle randomization.
- Incomplete progression logic.

This software is currently in alpha. Backups are strongly recommended.