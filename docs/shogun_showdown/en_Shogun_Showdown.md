# Shogun Showdown

## Where is the options page?

The [player options page for this game](../player-options) contains all the options you need to configure and export a config file.

## What does randomization do to this game?

In **Shogun Showdown**, your meta-progression, combat tools, and run unlocks are randomized into the Archipelago multiworld:

- **Heroes, Starting Decks & Abilities:** Playable heroes, their Main/Alt/Random starting tilesets, and their hero `SpecialMove` abilities are unlocked as multiworld items.
- **Combat Tiles & Skills:** All 42 combat tiles and 36 passive skills are shuffled into the item pool (minus your configured `starting_tiles` and `starting_skills`).
- **Ascension Days:** When `progressive_days` is enabled, Ascension Days 2–7 unlock via **Progressive Day** items.
- **In-Game Shop Upgrades:** When `randomize_shop_upgrades` is enabled, Skill, Consumable, and Service slot upgrades across the 5 in-run shops are randomized into the pool.
- **Fillers & Traps:** Skull bundles, Coins, Consumables, and optional Traps (`Skip a Turn`, `Take 1 Damage`, `Get Cursed`, `Lose a Consumable`, `Spawn a Charger`) are delivered via a cooldown-paced mid-run queue.

## What is the goal of Shogun Showdown?

The goal is configurable via `goal_type`:

- **Beat the Shogun (`beat_the_shogun`):** Defeat the Shogun on `goal_day` (1–6) with `goal_heroes` distinct heroes (1–5).
- **Beat ??? (`beat_corrupted_soul`):** Defeat the Day 7 final boss with `goal_heroes` distinct heroes.
- **Red Stamps / Black Stamps (`red_stamps` / `black_stamps`):** Earn the configured number of regular (Red) or ultimate (Black) Hero Stamps (`single_hero` or `total` across all heroes).

## What are the location checks?

- **Always Active:** Progression milestones (island clears, Daimyos, Shogun Days), individual Boss defeats, Camp Meta-Shop purchases, Hero Alt/Random tileset milestones, first-time Consumable pickups & uses, Run Milestones, and 12 natural combat/stamp feats (`Triple Combo`, `Quadruple Combo`, `Puppet Master`, `Stingy`, `Max Out Tile`, `Sniper`, `Colossal Attack`, `Honorable Death`, and the 4 single-hero stamp achievements).
- **Optional Sanity Pools:** `include_achievements` (11 challenge/mastery achievements), `randomize_shop_upgrades`, `region_sanity` (islands / per-day), `wave_sanity` (wave rooms / per-day), `stamps_as_checks` (red / red & black), `hero_clears_sanity` (per-hero / per-hero-per-day), and `enemy_sanity` (first kill of all 21 non-boss enemies).
- **Location Progress Classification:** Main-path progression/boss milestones and the first 3 Meta-Shop items default to `PRIORITY`, while ultra-late/grindy checks (`Unlock Everything`, `Defeat Shogun Day 6`, `<Hero> - Total Obliteration (Black Stamp)`, off-path branch bosses/enemies `Sato`/`Rei`/`Kabukai`/`Warden`/`Corrupted Progeny`, mastery achievements, and `Random Tileset Unlock` when `progressive_days` is off) default to `EXCLUDED` (filler/traps only).