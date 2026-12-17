# PowerWash Simulator 2

## Where is the options page?

The [player options page for this game](../player-options) contains all the options you need to configure and export a
config file.

## What does randomization do to this game?

Jobs are locked behind Archipelago unlock items. You start with one job and receive other job unlocks from the multiworld. Cleaning in jobs sends location checks back to the multiworld.

## What PowerWash Simulator 2 items can appear in other players' worlds?

- Job unlocks (for each enabled job)
- `A Job Well Done` (mcguffin item, when using the mcguffin goal)
- Filler items, including `$WashCoin`

## What checks are available?

Depending on your YAML settings, checks can come from:

- **Percentsanity**: cleaning progress milestones (configurable interval)
- **Objectsanity**: cleaning individual objects/parts
- **Stagesanity**: completing job stages
- **Bonustasksanity**: completing bonus tasks

## What is the goal?

- **McGuffin Hunt**: collect enough `A Job Well Done` items.
- **Level Hunt**: complete the required number of selected goal jobs.

## Notes

- This is an early proof-of-concept implementation.
- Job names currently use fixed human-friendly display names in the APWorld/mod contract.
- DLC jobs can be enabled in options if you own the DLC.