# PowerWash Simulator 2

## Where is the options page?

The [player options page for this game](../player-options) contains all the options you need to configure and export a
config file.

## What does randomization do to this game?

Jobs are locked behind Archipelago unlock items. You start with one job and receive other job unlocks from the multiworld. Cleaning in jobs sends location checks back to the multiworld.

## What PowerWash Simulator 2 items can appear in other players' worlds?

- Job unlocks (for each enabled job)
- `Shop Credit` items (with Shop Checks)
- Shop equipment unlock items (`{item} Unlock`, with Shop Equipment Shuffle)
- `A Job Well Done` (mcguffin item, when using the mcguffin goal)
- Filler items, including `$WashCoin`

## What checks are available?

Depending on your YAML settings, checks can come from:

- **Percentsanity**: cleaning progress milestones (configurable interval)
- **Objectsanity**: cleaning individual objects/parts
- **Stagesanity**: completing job stages
- **Bonustasksanity**: completing bonus tasks
- **Shop Checks**: buying washer equipment (washers, nozzles, extensions) in the in-game shop

With **Shop Checks**, credit-priced washer equipment that is not unlocked by default becomes shop locations (`Shop: {item name}`). The multiworld also contains `Shop Credit` items worth $1,000 each; the mod tracks your balance, and buying with it sends the check. Equipment you already own in your save can be bought again this way, and nothing in your save is charged or locked. Equipment must be bought cheapest first, and nozzles/extensions need their washer first. If an item is unavailable in your game (for example DLC-exclusive equipment you do not own), exclude that check with `exclude_locations`.

## What is the goal?

- **McGuffin Hunt**: collect enough `A Job Well Done` items.
- **Level Hunt**: complete the required number of selected goal jobs.

## Notes

- This is an early proof-of-concept implementation.
- Job names currently use fixed human-friendly display names in the APWorld/mod contract.
- DLC jobs can be enabled in options if you own the DLC.