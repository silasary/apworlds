# Final Fantasy Resonance Setup Guide

## Required software

- Final Fantasy Resonance (Steam, Windows), with the 2026-12-10 update
- [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS), a build for Unreal Engine 5.6
- The FFRArchipelago UE4SS mod, from the [latest release](https://github.com/wrjones104/ffresonance-archipelago/releases/latest)
- Archipelago 0.6.7 or later, with `ff_resonance.apworld` in its `custom_worlds` folder
- Optional: the `ModSettings` Blueprint mod from FFR Modding Tools, for fallback messages on the title screen. In game, the mod shows its messages in its own item feed.

## Installing the mod

1. Extract the `FFRArchipelago` zip into `FINAL FANTASY RESONANCE\FFRS\Binaries\Win64\ue4ss\Mods\`, so you have `Mods\FFRArchipelago\` with `enabled.txt`, `Scripts` and `Assets` in it.
2. If FFRRandomizer is installed, disable it by deleting or renaming its `enabled.txt`. It patches the same chest and enemy tables.

## Generating a game

1. Make a player options file. The Archipelago Launcher can make a template ("Generate Template Options"), or use the template yaml from the release.
2. Generate and host as usual.

## Connecting

1. Start the game.
2. In the Archipelago Launcher, start **Final Fantasy Resonance Client**.
3. Connect to the server with your slot name.
4. Pick **New Game (Archipelago)** on the title screen. The mod links the new save to the seed. To play an existing save instead, load it and type `/bind` in the client.

The mod pauses while any other save is loaded: it gives no items, sends no checks, and chests give their vanilla contents.

The client finds the mod folder through `ff_resonance_options.mod_folder` in `host.yaml`, which defaults to the usual Steam path. If the mod isn't there, the client looks in your other Steam libraries. To use another folder for one session, run `/modfolder <path>` in the client. Both accept the `FFRArchipelago` folder or the `Mods` folder that holds it. Write a Windows path in `host.yaml` with forward slashes or in single quotes: inside double quotes, YAML reads each backslash as an escape and `host.yaml` fails to load.

## Client commands

- `/modfolder [path]`: show or set the mod folder.
- `/bind`: link the save loaded in the game to this seed.
- `/resync`: ask the mod to report every chest and shiny the save says is looted, and resend all checks.
- `/deathlink`: turn DeathLink on or off for this session.

## DeathLink

Set `death_link: true` in your player options. When your whole party falls in a battle, every
other DeathLink player dies too. When one of them dies, an enemy hits your party in a battle. If
you are not in a battle at the time, it happens when your next battle starts. `death_link_mode`
picks the hit:

- `death` (the default): an enemy casts Execution, and you lose the battle.
- `doom`: an enemy casts Doom. Each party member falls after three of their own turns, unless you
  win the battle first. Nullify Doom protects a member.
- `hp_loss`: an enemy's attack takes `death_link_hp_loss` percent (30 by default) of each member's
  max HP. A member with less HP than that is knocked out.

When a DeathLink costs you the battle, Retry is greyed out on the game over screen, so you load a
save or go back to the title. Your game sends at most one DeathLink per battle.