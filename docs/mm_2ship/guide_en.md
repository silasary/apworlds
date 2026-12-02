# 2 Ship 2 Harkinian (MM) Setup Guide

## Required Software

- [2 Ship 2 Harkinian](https://www.2ship2harkinian.com/), which runs on Windows, Linux (Steam Deck included) and Mac.
- A The Legend of Zelda: Majora's Mask ROM (US version).
- Until Archipelago support is integrated into the main 2S2H builds, a build that includes it (see the releases on the
  Archipelago-2S2H page).
- If hosting or generating yourself, the `mm_2ship.apworld` from the same releases page.

Important: the apworld and the game build share location IDs, so they are released together and have to come from the
same release. If they don't match, the game tells you which 2S2H version the apworld was built for and refuses to touch
your save. Grab the matching pair from the releases page rather than mixing versions.

## Installation

### Installing 2 Ship 2 Harkinian

Follow the instructions in the README that comes with your 2S2H download to get the game set up, including extracting
the ROM assets from your Majora's Mask copy.

### How to play Archipelago on 2 Ship 2 Harkinian

In 2 Ship 2 Harkinian's quest select menu, select Archipelago and follow the on-screen instructions to enter your
server address, slot name and password. After creating the save file, it is linked to your Archipelago slot and will
automatically try to connect whenever it is loaded.

In the ESC menu you can find the built-in Archipelago console under the "Network" tab. The built-in check tracker in
the Randomizer section works in Archipelago saves, as do the usual 2S2H enhancements and quality-of-life options.

## Configure Archipelago Options

### Configure Your YAML File

The easiest way is to let the game write it for you. Set up the seed you want in 2S2H's Randomizer menu as usual,
then open the ESC menu, go to Network > Archipelago and press "Export YAML" under "Player Options File". That writes
every randomizer option you have set, plus your starting items, additional items and excluded checks, to
`archipelago/<slot name>.yaml` in your 2S2H folder, and opens that folder for you. Copy the file into your
Archipelago installation's `Players` folder, or upload it at https://archipelago.gg/uploads. Options that only exist
in Archipelago, such as `progression_balancing` and `accessibility`, are left at their defaults and can be added by
hand afterwards.

To write one from scratch instead: in the Archipelago Launcher, choose "Install APWorld" and pick the
`mm_2ship.apworld` file that came with your download. Then choose "Generate Template Options", which writes template
yamls into your Archipelago installation under `Players/Templates`. Edit `2 Ship 2 Harkinian (MM).yaml` in your text
editor of choice; every option carries a description of what it does.