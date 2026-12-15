# Playrooms Archipelago Setup

1. Install [BepInEx 6 (IL2CPP, bleeding edge build for Unity 6)](https://builds.bepinex.dev/projects/bepinex_be) into the game folder and start the game once so it generates the interop assemblies.
2. Copy `PlayroomsAP.dll` and `Archipelago.MultiClient.Net.dll` (+ `Newtonsoft.Json.dll` if not already present) into `BepInEx/plugins/PlayroomsAP/`.
3. Start the game. On the main menu, enter server, slot and password in the AP panel, then start a **new** save.
4. Put `playrooms.apworld` into Archipelago's `custom_worlds` folder to generate.