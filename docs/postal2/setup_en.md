# SETUP GUIDE
## Files

| File | Where it goes |
| --- | --- |
| `Archipelago.u` | Postal 2 `System` folder **(NOT NEEDED IF YOU'VE SUBSCRIBED ON THE STEAM WORKSHOP)** |
| `Archipelago.int` | Postal 2 `System` folder **(NOT NEEDED IF YOU'VE SUBSCRIBED ON THE STEAM WORKSHOP)** |
| `postal2.apworld` | Archipelago custom worlds folder (Install APWorld option within Archipelago launcher) |
| `postal2.yaml` | Archipelago Default YAML (technically optional since you can generate your own), placed in the 'Players' folder |

The `.u` and `.int` files are the in-game mutator. The apworld and YAML are your Archipelago files. 

## Installing the Mutator 
### IMPORTANT: **SKIP THIS IF YOU'VE SUBSCRIBED TO THE STEAM WORKSHOP VERSION**

1. Download `Archipelago.u` and `Archipelago.int` from this release.
2. In Steam, right-click **POSTAL 2** → **Manage** → **Browse local files**.
3. Open the `System` folder. A typical system path:
`C:\Program Files (x86)\Steam\steamapps\common\POSTAL2Complete\System`
If you use another Steam library folder, it is `steamapps\common\POSTAL2Complete\System` on that drive.
4. Copy both files into that `System` folder. 

Put them in the **main** Postal 2 `System` folder. Do not put them in `Paradise Lost\System`, `ShareThePain\System`, or the POSTed (`POSTAL2Editor`) folder unless you would like to play from the editor version of the game (for some reason).

On first launch, create a **new save**. If you need to continue, load your most recent save.

## Installing the Archipelago World

1. Install [Archipelago 0.6.8](https://archipelago.gg) if you do not have it already. 
   **Note**: I playtested this mod using Archipelago 0.6.7 and 0.6.8, but it might work with earlier versions that you have installed.
2. Download `postal2.apworld` from this release. Double-click the downloaded file to install it automatically. If this does not work for whatever reason, in the Archipelago Launcher select **Install APWorld** and select the file, or copy the file into Archipelago's `custom_worlds` folder. Restart the Launcher to see the client properly.
3. Download `postal2.yaml`. Edit it to your liking and then copy it into Archipelago's `Players` folder. Set `name:` to your slot name. Alternatively, you can use the Options Creator in the Archipelago launcher to create your YAML.
4. Generate your game locally, then host or join the room. Hosts can upload a pre-generated zip to the website if they wish to run it there.

## Play

1. Archipelago Launcher → **Postal 2 Client**. Connect with host:port, slot name (same as the YAML `name:`), and password if any. Keep that window open while you're playing.
2. Start **POSTAL 2**.
3. **New Game** → **Workshop** → **Archipelago**.
4. You should see "Postal 2 connected" in the client log. If the client isn't running when you start the mutator, New Game keeps you at Monday Home until you connect in the client.

See the [README](https://github.com/SmashUniverse64/postal2-archipelago#postal-2-archipelago) to learn about all the new mechanics and YAML options!