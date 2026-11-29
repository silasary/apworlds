### How To Play

BEFORE MODDING, PLEASE INSTALL AND RUN KHDDD AT LEAST ONCE.

1. Install OpenKH and Lua Backend
- Download the latest release of OpenKH here: https://github.com/OpenKH/OpenKh/releases/tag/latest
- Extract the files to a directory of your choosing.
- Open OpenKh.Tools.ModsManager.exe and run first time set up.
- When prompted for game edition, choose PC, choose which platform you are playing on (**Both Steam and EGS versions are supported!**), navigate to your KH 2.8 installation folder in the path box, then click "Next".
- When prompted, install Panacea. Make sure you have the Kingdom Hearts 2.8 collection selected, then click "Next".
- When prompted, check KH3D and click "Install and Configure Lua Backend" then click "Next".
- Extracting game data for KHDDD is unnecessary.
- Click "Finish".

2. Open "OpenKH.Tools.ModsManager.exe
3. Click the drop down menu at the top-right and choose "Dream Drop Distance"
4. Click Mods>Install a New Mod
5. In "Add a new mod from GitHub", paste "LuxMake/KHDDD-AP"
- OPTIONAL: If you wish to play with no AI-generated code, you can expand "More Options". Then, in the "Branch" box, type in "no-ai".
- Playing this version of the mod will prevent certain icons from displaying, as code needed to display them will be removed in this version.
- When deciding which version to play, please note that AI-generated functions are restricted to code that is not essential for the mod to work.
6. Click Install
7. Navigate to Mod Loader and click "Build Only"
8. Double-click the "khddd.apworld" file to install it to your custom_worlds folder
9. Run ArchipelagoLauncher.exe
10. Click "Generate Template Options". This will open the file explorer
11. Find "Kingdom Hearts Dream Drop Distance.yaml" and copy it to /Players/
12. Open the YAML file and change the line that says "name: Player{number}" to your desired player name
13. Adjust the settings in the YAML to your liking
- Instead of editing the yaml yourself, you can also use the "Options Creator" tool in the Archipelago Launcher.
- This lets you create your own configs without having to worry about syntax.
14. Run ArchipelagoGenerate.exe or click "Open" under the Generate option in the Archipelago Launcher
15. Take the newly created AP_XXX.zip file in /output/ in upload it here: https://archipelago.gg/uploads
16. Open ArchipelagoLauncher.exe
17. Click "KHDDD Client". In the new window that appears, Connect to your Archipelago server.
18. In OpenKH, click "Mod Loader", then "Build and Run"
19. Once the game launches, start a New Game (or load a save file if applicable)
20. Play