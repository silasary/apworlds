# Mega Man X4

## Required Software

* A legally acquired US ROM of Mega Man X4 for the Playstation
* A legally acquired Playstation BIOS
* [DuckStation](https://github.com/stenzek/duckstation/releases) on Windows or Linux

* The built-in Archipelago client, which can be installed [here](https://github.com/ArchipelagoMW/Archipelago/releases)

## Configuring your YAML file

### What is a YAML file and why do I need one?

Your YAML file contains a set of configuration options which provide the generator with information about how it should
generate your game. Each player of a multiworld will provide their own YAML file. This setup allows each player to enjoy
an experience customized for their taste, and different players in the same multiworld can all have different options.

### Where do I get a YAML file?

Check the releases page for the latest version of the YAML. Alternatively you can generate your own using the Archipelago Launcher.

## Connect to the MultiServer

Run DuckStation once first and finish its setup (BIOS and controller), then close it.

1. Install the APWorld
2. Run your .apmmx4 file with the Archipelago Launcher
3. The first time, you will be asked for your Mega Man X4 (USA) .bin file and your DuckStation program
4. The client patches the game, starts DuckStation and connects. The **Mega Man X4** tab shows what is connected, what you have and what to do next

### Manual setup

1. In DuckStation's `settings.ini`, with DuckStation closed, set:

       [Hacks]
       ExportSharedMemory = true

2. Apply the XDelta patch to your ROM, for example with https://kotcrab.github.io/xdelta-wasm/
3. Start the patched game in DuckStation
4. Run the Mega Man X4 Client from the Archipelago Launcher and connect

## FAQ

### Help! My controller isn't working!
* Mega Man X4 is from a time before analog sticks. In DuckStation's controller settings, set port 1 to Digital Controller

### The client keeps waiting for DuckStation
* Close DuckStation and open your .apmmx4 again, or set `ExportSharedMemory = true` as shown above
* Don't run DuckStation as administrator unless the client does too

### I don't have a .apmmx4 file
* You are running an old version of the apworld
* Either:
	* Update to the newest apworld
	* Use the manual setup instructions
		* You might want to update your apworld anyway though after you're done

### I only get the armor capsule in Cyber Peacock's stage
* When playing as Zero, that's currently the way it is
* The other locations don't have any items in them though, so don't worry about it

### I am playing as Black Zero and something isn't working
* Playing as Black Zero will cause issues and crash the game