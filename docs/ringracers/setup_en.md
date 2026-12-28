# Dr. Robotnik's Ring Racers Randomizer Setup Guide

## Expected software

- [Archipelago](https://github.com/ArchipelagoMW/Archipelago/releases/latest)
- [ringracers.apworld](https://codeberg.org/TehRealSalt/RingRacersAP/releases)
- [Ring Racers AP client](https://codeberg.org/TehRealSalt/RingRacersAP/releases)

## Getting started

You might want to install [Archipelago](https://github.com/ArchipelagoMW/Archipelago/releases/latest), if you haven't already.
It is technically not necessary if you are only connecting to a game, but I highly recommend doing this step anyways because it adds some useful utilities.

### Install the APWorld

1. Open the Archipelago Launcher, search for "Install APWorld" and open it.
2. Navigate to where you downloaded the `ringracers.apworld` file, select it and hit OK.
3. Close and re-open the Archipelago Launcher. **Leaving it open after installing an APWorld may not refresh the world list properly!**

### Creating an options YAML

An options file, or YAML, is needed before playing.
It determines the slot name you use to connect, and which parts of the game are randomized.
There's a handful of ways to do this:

1. Options Creator
    1. In the Archipelago Launcher, search for "Options Creator" and open it.
    2. Select "Dr. Robotnik's Ring Racers" from the list.
    3. Use the UI to pick your preferred options. Hover over option names if you are not sure what an option does.
    4. Click "Export Options" to save it.
2. Any text editor
    1. Get a copy of the `Dr. Robotnik's Ring Racers.yaml` template file.
        - [Simply download it from the same place you got Ring Racers AP from](https://codeberg.org/TehRealSalt/RingRacersAP/releases)
        - In the Archipelago Launcher, search for "Generate Template Options" and open it. This should open a folder with the template file newly generated.
    2. Edit with any text editor to set your preferred options.
    3. Save a copy of it.

### Create a room

Either you or someone that you know needs to generate the multiworld and host a room.
There's several different ways to do this, so it is generally out of the scope of this guide.
Here is a simplified breakdown for basic singleplayer usage:

1. In the Archipelago Launcher, search for "Browse Files" and open it.
2. Open the "Players" folder, place your options YAML file here.
3. Search for "Generate" in the launcher and open it. This will create a randomization output file of all of the game's items.
4. Search for "Host" in the launcher and open it. This should open a file selector in the folder where it made the output file.
5. Select the latest output file. It should now be hosting on `127.0.0.1:38281` by default. See "Run the client" on how to connect!
6. In the event that you ever close the server: opening "Host" again and selecting the same output file will reload all progress made.

More complicated setups (such as multiplayer) are better left to another guide! Try the official [Archipelago Setup Guide](https://archipelago.gg/tutorial/Archipelago/setup_en#generating-a-game) if you're stuck.

### Run the client

Once the room is up, all you need to do left is to connect and start playing.

#### Windows

1. Download `ringracers-ap.zip`.
2. Extract into its own folder. If you are updating an existing install, overwrite any existing files with the new ones.
    - **WARNING**: It is **highly recommended** to make a completely separate folder for Ring Racers AP.
    Do not extract into the same folder as another Ring Racers install.
    I am not responsible for save file destruction or any other issues if you do not follow this advice!
3. Run `ringracers-ap.exe`.

#### Linux

1. Set up [Flatpak](https://flatpak.org/setup/) for your system, if you haven't already.
2. Download `ringracers.flatpak`.
3. In your terminal, enter `flatpak install --user [path to ringracers.flatpak]`.
4. Run it as you would any other application installed to your system, or by entering `flatpak run page.codeberg.TehRealSalt.RingRacersAP` into your terminal.

### Connect to a room

1. Run the client.
2. Set up any options as necessary. Everything is unlocked during start-up to make profile setup painless.
3. Go to "Room Setup", fill in the server details, and the name that you set in your options YAML.
4. Review that everything looks correct, then press "Connect".
5. Have fun!