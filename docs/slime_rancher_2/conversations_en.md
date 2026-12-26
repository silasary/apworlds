# Slime Rancher 2 — Conversation Checks

This guide covers which rancher conversations can be location checks, what makes each one happen,
and why some take so long. The timings were read from the game itself (game update 1.3).

## The options

| Option | What it does |
|---|---|
| `conversation_checks` | Which CommStation calls are checks: `none` (default), `conditional` (10) or `all` (79) |
| `progressive_rancher_contact` | Locks the calls behind five items that unlock the ranchers one at a time (default: off) |
| `randomize_gigi_conversations` | Makes 18 of Gigi's Grey Labyrinth conversations checks (default: off) |
| `conversation_wait_time` | Scales the waits between calls, from 10% to 200% (default: 100%) |

**`none`** — No calls are checks, and ranchers give their vanilla gifts. Three gifts still arrive
as Archipelago items instead, because every seed treats them as items: the Radiant Projector
Blueprint, the Archive Key Component and the Refinery Link.

**`conditional`** — Each rancher's first call and the calls tied to progress. They are marked in the
tables below. The last arrives after about 20 in-game days.

**`all`** — Every call, decoration blueprints and stories included. The last arrives after about
89 in-game days, so this suits long asynchronous games, or a lower `conversation_wait_time`.

When a call is a check, its vanilla gift is replaced by whatever Archipelago placed there.

With `exclude_rng_slimes` on, `BOb: Yolky 1` is not a check, because it needs a Yolky encounter.

## Progressive Rancher Contact

Many calls need nothing but time, so without this option they can hold items needed early in the
seed. Turning on `progressive_rancher_contact` adds five **Progressive Rancher Contact** items to the
pool and moves the calls later. It needs `conversation_checks` set to `conditional` or `all`.

No rancher calls until you receive the first one. Each copy lets the next rancher call:

1. Viktor
2. Mochi
3. Ogden
4. Thora
5. BOb

A contact lets a rancher call; their other requirements and waits still apply. Until then the
rancher simply behaves like someone you haven't met yet.

## How calls are chosen

- Each rancher has several lists: a story, one or more sets of gifts, and small talk.
- **Each list hands out one call at a time**, then waits several in-game days before the next.
  That wait is why a full set of gifts takes so long.
- Most lists open only after a certain story call, so whatever that call needs, the whole list needs.
- Once a set is well under way, ranchers also send repeat gifts. These are never checks, and they
  can push the next new gift back by a day or so.
- When a rancher has nothing new, calling them plays a short line of small talk (the game calls these
  "deflects"). These are never checks.

A new call waits at the CommStation until you take it, but **the next wait only starts once you
do**. Visiting the station every in-game day is the fastest way through. Sleeping passes the time.

## How long it takes

Assuming one CommStation visit per in-game day and every other requirement already met:

| `conversation_wait_time` | Last call with `all` | Last call with `conditional` |
|---|---|---|
| 200% | day 178 | day 40 |
| 100% (default) | day 89 | day 20 |
| 50% | day 42 | day 12 |
| 25% | day 28 | day 8 |
| 10% | day 20 | day 8 |

The "Earliest day" columns below use the same assumptions at 100%, counting from Viktor's first call.

---

## Viktor

**First call:** after activating any Research Drone, or 2 in-game days in the Conservatory.

| Location | Gives in vanilla | Also in `conditional` | Earliest day |
|---|---|---|---|
| Viktor: Intro Call | Home Teleporter Yellow | Yes | 0 |

**Story** — starts 4 days after his first call, then every 4 days, in order. The Radiant Projector
call also needs the Boom Gordo (Ember Valley) or the Flutter Gordo (Starlight Strand) popped.

| Location | Gives in vanilla | Also in `conditional` | Earliest day |
|---|---|---|---|
| Viktor: Cipher 1 | — |  | 4 |
| Viktor: Cipher 2 | — |  | 8 |
| Viktor: Cipher 3 | — |  | 12 |
| Viktor: Radiant Projector Blueprint | Radiant Projector (always an Archipelago item) | Yes | 16 |

**Home teleporters** — start 3 days after Cipher 2, then every 5 days, in order.

| Location | Gives in vanilla | Also in `conditional` | Earliest day |
|---|---|---|---|
| Viktor: Home Teleporter Blue | Home Teleporter Blue |  | 11 |
| Viktor: Home Teleporter Red | Home Teleporter Red |  | 17 |
| Viktor: Home Teleporter Green | Home Teleporter Green |  | 22 |

**Teleporters** — start 5 days after Home Teleporter Green, then every 7 days, in order.

| Location | Gives in vanilla | Also in `conditional` | Earliest day |
|---|---|---|---|
| Viktor: Teleporter Pink | Teleporter (Pink) |  | 27 |
| Viktor: Teleporter Blue | Teleporter (Blue) |  | 34 |
| Viktor: Teleporter Grey | Teleporter (Grey) |  | 41 |
| Viktor: Teleporter Violet | Teleporter (Violet) |  | 48 |

**Decorations** — start 1 day after Cipher 1, then every 5 days, in order.

| Location | Gives in vanilla | Also in `conditional` | Earliest day |
|---|---|---|---|
| Viktor: Large Pinwheel Blueprint | Large Pinwheel |  | 5 |
| Viktor: Small Pinwheel Blueprint | Small Pinwheel |  | 10 |
| Viktor: Streamer Blueprint | Streamer |  | 15 |
| Viktor: Streamer Scarf Blueprint | Streamer Scarf |  | 20 |
| Viktor: Simple Flag Blueprint | Simple Flag |  | 25 |
| Viktor: Wind Socks Blueprint | Wind Socks |  | 30 |
| Viktor: Attention Flag Blueprint | Attention Flag |  | 35 |
| Viktor: Cautious Flag Blueprint | Cautious Flag |  | 40 |
| Viktor: Curious Flag Blueprint | Curious Flag |  | 45 |

**Gadget Introduction** (`Viktor: Gadget Introduction`; gives the Med Station, Simple Table and
Simple Chair) — has no wait. It needs his first call and the Resource Harvester
crafted at the Fabricator. Receiving the Resource Harvester as an item does not count.

## Mochi

**First call:** 1 day after Viktor's (day 1).
`Mochi: Intro Call` is in `conditional`. Its vanilla gift, the Refinery Link, is always an Archipelago item.

**Everything else Mochi says needs one of these four Research Drones activated**, plus the Drone
Access Key if your seed uses it:

- Ember Valley - Before 3-geyser main area
- Ember Valley - Below Angler ruins
- Starlight Strand - Start of Blue area
- Starlight Strand - In front of Honey Gordo

**Story** — starts 5 days after her first call, then every 5 days, in order. The Archive Key call also
needs the Grey Labyrinth Gate drones in **both** Ember Valley and Starlight Strand.

| Location | Gives in vanilla | Also in `conditional` | Earliest day |
|---|---|---|---|
| Mochi: Drone Story 1 | — |  | 6 |
| Mochi: Drone Story 2 | — |  | 11 |
| Mochi: Archive Key | Archive Key Component (always an Archipelago item) | Yes | 16 |

**Gifts** — start 3 days after Drone Story 1, then every 4 days.

| Location | Gives in vanilla | Also in `conditional` | Earliest day |
|---|---|---|---|
| Mochi: Market Link | Market Link |  | 9 |
| Mochi: Root Arches Blueprint | Root Arches |  | 13 |
| Mochi: Violet Swirl Shroom Blueprint | Violet Swirl Shroom |  | 17 |
| Mochi: Short Pink Coral Columns Blueprint | Short Pink Coral Columns |  | 21 |
| Mochi: Ash Blooms Blueprint | Ash Blooms |  | 25 |
| Mochi: Tall Ashwood Blueprint | Tall Ashwood |  | 29 |
| Mochi: Short Red Ashwood Blueprint | Short Red Ashwood |  | 33 |
| Mochi: Rounded Magma Pool Blueprint | Rounded Magma Pool |  | 37 |
| Mochi: Pink Glow Shroom Blueprint | Pink Glow Shroom |  | 41 |
| Mochi: Gnarled Ashwood Blueprint | Gnarled Ashwood |  | 45 |
| Mochi: Azure Glow Shroom Blueprint | Azure Glow Shroom |  | 49 |
| Mochi: Medium Red Ashwood Blueprint | Medium Red Ashwood |  | 53 |

## Ogden

**First call:** 2 days after Mochi's (day 3).
`Ogden: Intro Call` is in `conditional`. Vanilla gift: Portable Water Tap.

**Everything else Ogden says needs a visit to Ember Valley.**

**Story** — starts 4 days after his first call, then every 4 days, in order. Rainbow Story 2 also needs
a visit to Starlight Strand, and Rainbow Story 3 comes after it.

| Location | Gives in vanilla | Also in `conditional` | Earliest day |
|---|---|---|---|
| Ogden: Rainbow Story 1 | — |  | 7 |
| Ogden: Rainbow Story 2 | — |  | 11 |
| Ogden: Rainbow Story 3 | — |  | 15 |

**Gifts** — start 3 days after Rainbow Story 1, then every 5 days.

| Location | Gives in vanilla | Also in `conditional` | Earliest day |
|---|---|---|---|
| Ogden: Super Hydro Turret | Super Hydro Turret |  | 10 |
| Ogden: Portable Scare Slime | Portable Scare Slime |  | 16 |
| Ogden: Tall Emerald Cypress Blueprint | Tall Emerald Cypress |  | 22 |
| Ogden: Emerald Shrubs Blueprint | Emerald Shrubs |  | 28 |
| Ogden: Amber Shrubs Blueprint | Amber Shrubs |  | 34 |
| Ogden: Ochre Poppies Blueprint | Ochre Poppies |  | 40 |
| Ogden: Emerald Vine Trellis Blueprint | Emerald Vine Trellis |  | 46 |
| Ogden: Pink Bonsai Blueprint | Pink Bonsai |  | 52 |
| Ogden: Azure Shrubs Blueprint | Azure Shrubs |  | 58 |
| Ogden: Amber Cypress Blueprint | Amber Cypress |  | 64 |
| Ogden: Medium Pink Coral Columns Blueprint | Medium Pink Coral Columns |  | 70 |

## Thora

**First call:** 3 days after Ogden's (day 6).
`Thora: Intro Call` is in `conditional`. Vanilla gift: Taming Bell. Thora's calls need only time.

**Story** — starts 5 days after her first call, then every 5 days, in order.

| Location | Gives in vanilla | Also in `conditional` | Earliest day |
|---|---|---|---|
| Thora: Big News 1 | — |  | 11 |
| Thora: Big News 2 | — |  | 16 |
| Thora: Big News 3 | — |  | 21 |

**Gifts** — start 3 days after Big News 1, then every 6 days.

| Location | Gives in vanilla | Also in `conditional` | Earliest day |
|---|---|---|---|
| Thora: Pink Mangrove Blueprint | Pink Mangrove |  | 14 |
| Thora: Gordo Snare Advanced | Gordo Snare Advanced | Yes | 20 |
| Thora: Rainbow Grass Blueprint | Rainbow Grass |  | 26 |
| Thora: Pink Grass Blueprint | Pink Grass |  | 33 |
| Thora: Amber Grass Blueprint | Amber Grass |  | 40 |
| Thora: Short Palm Blueprint | Short Palm |  | 47 |
| Thora: Green Grass Blueprint | Green Grass |  | 54 |
| Thora: Red Grass Blueprint | Red Grass |  | 61 |
| Thora: Goldpetal Flowers Blueprint | Goldpetal Flowers |  | 68 |
| Thora: Azure Grass Blueprint | Azure Grass |  | 75 |
| Thora: Cinder Spike Blossoms Blueprint | Cinder Spike Blossoms |  | 82 |
| Thora: Sunfire Daisies Blueprint | Sunfire Daisies |  | 89 |

## BOb

**First call:** 1 day after Thora's, and 2 days after your first visits to Ember Valley **and**
Starlight Strand (day 7). `BOb: Intro Call` is in `conditional`. Vanilla gift: Rainbow Mound.

**Gifts** — start 5 days after the first call, then every 5 days.

| Location | Gives in vanilla | Also in `conditional` | Earliest day |
|---|---|---|---|
| BOb: Rainbow Lumps Blueprint | Rainbow Lumps | Yes | 12 |
| BOb: Thin Cave Pillar Blueprint | Thin Cave Pillar |  | 18 |
| BOb: Rock Clump Blueprint | Rock Clump |  | 24 |
| BOb: Short Magma Clump Blueprint | Short Magma Clump |  | 30 |
| BOb: Rock Fragments Blueprint | Rock Fragments |  | 36 |
| BOb: Stalagmite Cluster Blueprint | Stalagmite Cluster |  | 42 |
| BOb: Rock Cluster Blueprint | Rock Cluster |  | 48 |
| BOb: Sharp Boulder Blueprint | Sharp Boulder |  | 54 |

**Yolky call** (`BOb: Yolky 1`, in `conditional`) — 1 day after the first call, once you have
encountered a Yolky Slime (day 8). Gives nothing in vanilla.

---

## Gigi

Gigi doesn't use the CommStation. She talks through projectors around the Grey Labyrinth, so her
conversations come from exploring and from story progress, with no waits. They are checks only with
`randomize_gigi_conversations` on. That option works with any `conversation_checks` setting and has no
effect with the `labyrinth_open` goal.

All 18 need Grey Labyrinth access. The one marked * also needs everything the Prismacore fight needs:
the Nullifier, all five Harmonizers rung, the Water Tank, and the Prisma Shards in a shard hunt.

- **Intro Alt** plays when you talk to an entrance projector again after **Intro**.
- **Detector** counts whichever version you hear; it changes once you own the Disruption Detector.
- The Disruption Detector she offers in that talk is always an Archipelago item, with this option on or
  off. If the seed had no room for it, there isn't one.
- Her reminders and the talks during and after the fight are never checks, because they can be
  skipped for good.
- Most of her projectors shut down after the game's ending. Stabilizing the Prismacore sends any of
  these checks you missed.

- Gigi: Intro
- Gigi: Intro Alt
- Gigi: Hub
- Gigi: Shadow Plort
- Gigi: Architecture
- Gigi: Detector
- Gigi: Secret
- Gigi: Dream World
- Gigi: Dream Gold
- Gigi: End (Temp)
- Gigi: Entering Terrarium
- Gigi: Miniature Museum
- Gigi: Outside Gold Room
- Gigi: Alcove With Tree
- Gigi: Core Intro
- Gigi: Rewards Kiosk
- Gigi: Hydro Shower
- Gigi: Start Fight *