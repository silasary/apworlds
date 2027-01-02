# Setup guide for Star Fox 64

## Prerequisites

You will need the Star Fox 64 v1.1 ROM. MD5s of supported files:
* `741a94eee093c4c8684e66b89f8685e8`
* `ef9a76901153f66123dafccb0c13cd94`

You can play on an emulator or on a real Nintendo 64 console using a flashcart.

* Emulators: any emulator supported by [EmuLoader](https://github.com/Killklli/EmuLoader/#supported-emulators) should work. The client connects to the running emulator automatically.
* Flashcarts: any flashcart supported by [N64Flashcart](https://github.com/Auztin/AP-N64-Flashcart#cart-support) should work. The client connects to the game automatically, uploading the patched ROM when needed.
  * The EverDrive 64 X7, SummerCart 64 and 64 Drive use an FTDI USB driver. Windows usually installs it automatically; if your computer does not recognise the cart, the driver can be found [here](https://ftdichip.com/drivers/d2xx-drivers/).
  * The EverDrive 64 Pro is a standard serial device and needs no extra driver.
  * The EverDrive 64 v3.0 also works if it runs OS 3.06; it then acts like an X7.
  * The Nintendo 64 Expansion Pak is required.

## Configuration & Playing

### In development

This world is currently in development, which means it is only available as a custom world in `.apworld` format. The [releases](https://github.com/Auztin/AP-Star-Fox-64/releases/latest) page has the file you need (`star_fox_64.apworld`). If you've installed Archipelago, you can double click this file to have Archipelago install the `.apworld` file for you. If you don't, or if that doesn't work, use the Archipelago Launcher's `Browse Files` button to find the Archipelago directory and manually place the `.apworld` file in the `Archipelago/custom_worlds/` folder. The .apworld includes everything the client needs, including its dependencies.

### Patched ROM

Once `star_fox_64.apworld` is in the correct location and you've restarted the launcher, you will find the `Star Fox 64 Client` in the Archipelago Launcher. When you start this client for the first time, it will ask you to provide the original `Star Fox 64 v1.1` ROM. Once provided, the client will then generate a patched ROM in the Archipelago folder. This patched ROM can be used for all generated seeds of the same version. The location of the original ROM will be saved and automatically used to patch new versions.

### Generic instructions

* Open the `Star Fox 64 Client` using the Archipelago Launcher.
* If prompted, provide the original `Star Fox 64 v1.1` ROM.
* Start the game:
  * If you are using an emulator, start the emulator with the [patched ROM](#patched-rom). The client will find the running emulator and connect to it automatically. No connector scripts are needed.
    * BizHawk users: it is recommended to enable AutoSaveRAM. Every 5s is fine.
  * If you are using a flashcart, plug it into a USB port. The client will find the cart and upload the patched ROM for you. If the game doesn't automatically start, you may need to power on or reset the console.
    * The game's save file can be found next to the patched ROM. It is automatically backed up and reuploaded over USB.
    * Alternatively (with the exception of 64 Drive), you can copy the patched ROM to your SD card and boot the game manually. This can save time as the game won't need to be uploaded to the flashcart every cold boot (particularly as the EverDrive 64 X7 has slow USB speeds).
      * This disables the USB-based save transfer and uses only the save on your SD card (like the flashcart normally would).
    * If the client does not find your cart, check the driver notes in [Prerequisites](#prerequisites).
* The client keeps searching for the game, so you can start the emulator or plug in the cart at any time.
* Once you have a room hosted, connect the `Star Fox 64 Client` to the room.
* You are now ready to play!

It's worth noting that the `/autostart` command can automatically start the emulator for you with the patched ROM. It will ask you to provide the location of the emulator executable (such as `EmuHawk.exe`) the first time, and then remember it. `/autostart` can also work for other platforms. You just need to provide the location of the executable. The path to the patched ROM is passed to the program automatically.

The configuration for `/autostart` is located in the `host.yaml` file in your Archipelago folder (you can also use the `Open host.yaml` launcher entry).

### Universal Tracker (optional)

[Universal Tracker](https://github.com/FarisTheAncient/Archipelago/releases) (UT) is an alternative to the client's built in logic Tracker.

To use it:

* Download `tracker.apworld` from the releases page linked above and install it the same way as `star_fox_64.apworld` (see [In development](#in-development)).
* Restart the `Star Fox 64 Client`.

The client will then use UT automatically. No further configuration is needed, and you do not need a yaml in the Players folder for it. UT replaces the built in logic Tracker and its `/tracker` command. UT integration is enabled by default; use `/integrate_ut` to turn it off (or back on), then restart the client.