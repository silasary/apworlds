# Universal Tracker — first playable version

This APWorld supports Universal Tracker without a local YAML. Install this
APWorld alongside Universal Tracker, generate a NEW run using this version,
then connect UT to your LET IT DIE slot. Your original gameplay options are
restored from slot data before UT reconstructs the world.

Runs generated before tracker schema 1 (R43) need to be regenerated: their item
placement was not generated with these access rules. Updating the APWorld does
not rewrite an existing seed, and no native DLL update is needed for this feature.
Keep your currently validated native DLL. Restart Archipelago Launcher/client after
installing the APWorld so the new Python code is loaded.

## Access rules

Each boss requires a total number of received base-stat progressives across HP,
STM, STR, DEX, VIT and Luck ONLY. Death Bag, Skill Slots, Rage Gauge and starting
values do not add to this count. An eligible weapon and, where specified, armor
must also meet the minimum equipment tier and be wearable with your configured
base stats plus received character stat progressives. Higher tiers qualify.
Native requirement arithmetic is shared with MasterySanity and includes the
actual enhancement of each weapon and armor blueprint. Temporary buffs, decals
and equipment stat bonuses are not assumed.

Bosses requiring armor also require at least FOUR total Death Bag slots: one
weapon, one head, one body and one pair of legs. Coen on 3F requires one slot
for its weapon, since its route has no armor requirement. Skill Slots and Rage
Gauge requirements are actual capacities (starting value plus configured gains),
not a count of those particular progressive items.

Equipment tiers use the existing faction/tier catalogue, not native star rarity
or the number of progressive copies. For example a family with tiers [1,2,4,5]
reaches tier 4 on receipt three. Repeated tiers remain distinct receipts.

With Group Armor Sets disabled, a head, body and legs of the required tier may
belong to DIFFERENT families. With it enabled, one qualifying progressive armor
set supplies all three pieces. Weapons remain separate in both modes.

The minimum route to each boss is accessible after the preceding boss's
requirements. Its boss check requires the current threshold; other maps of
that phase also require that threshold. Initially IKEGARA, IMOKAWA-CHO and
TAMATA are accessible, but Coen needs a tier 1+ weapon and five character
progressives. Other 1F–3F maps stay out of logic until then.

| Boss | Character progressives | Weapon tier | Armor tier | Skill slots | Rage Gauge |
|---|---:|---:|---:|---:|---:|
| 3F Coen | 5 | 1 | None | 0 | 0 |
| 6F Jin-Die | 10 | 1 | 1 | 0 | 0 |
| 10F Max Sharp | 20 | 2 | 2 | 1 | 0 |
| 11F Goto-9, via 11F–13F route | 40 | 2 | 2 | 1 | 0 |
| 16F Jin-Die | 65 | 2 | 2 | 1 | 0 |
| 20F Jackson | 80 | 3 | 3 | 2 | 0 |
| 23F Goto-9 | 90 | 3 | 3 | 2 | 0 |
| 26F Coen / Jin-Die | 100 | 3 | 3 | 2 | 0 |
| 30F Crowley | 110 | 4 | 4 | 3 | 0 |
| 32F U-10 | 115 | 4 | 4 | 3 | 0 |
| 34F Coen | 120 | 4 | 4 | 3 | 0 |
| 36F Goto-9 | 125 | 4 | 4 | 3 | 0 |
| 38F Jin-Die | 130 | 4 | 4 | 3 | 0 |
| 40F Taro Gunkanyama | 140 | 5 | 5 | 4 | 2 |
| Floors 42–45, all branches | 150 | 5 | 5 | 5 | 2 |
| Floors 46–49, all branches | 160 | 6 | 6 | 5 | 2 |
| Floor 50 and the 51F goal | 170 | 6 | 6 | 5 | 2 |

The selected goal excludes maps/checks above its final floor: 10F, 20F, 30F,
40F, or the new arrival goal at 51F.
Impossible option combinations are rejected during generation with an explicit
message: for example a 40F goal with maximum tier 2 or fewer than 140 base-stat
progressives. Requirements are never silently reduced to fit the YAML. Pools that cannot
supply the required capacities or wearable equipment are rejected as well.

New runs carry boss_logic_schema=2 in tracker slot data. Earlier boss markers
retain their original counting rules and thresholds in UT, matching their
original placements. Generate a new run to use the revised requirements.
The 51F goal needs at least 170 base-stat items, tier6 wearable weapon/armor,
five Skill Slots and two Rage Gauge; invalid pools are rejected explicitly.
For placement, a blueprint must remain wearable through its possible upgrades,
as in MasterySanity; UT uses the actual highest received enhancement of each
unlocked blueprint. Distinct earlier blueprint ranks remain available. Reaper
sets need one wearable head option, not both alternative glasses.

Visits and Haters use their exact map. Minibosses additionally require their
boss threshold. Screamer and Tuber checks remain repeatable aggregate counters
in their existing ten-floor bands; entering the first logical route of the band
enables that band's counters. Detailed per-map Tuber spawn restrictions are not
part of this version. The tracker models logical feasibility, not enforced
barriers in the running game; completing a check out of logic still sends it.

New runs using catalogue version 2 omit Hater checks in the twelve Forcemen
rooms (three per ten-floor band); their Visit checks remain. Legacy runs with
catalogue version 1 keep their original location list when reconstructed by UT.
Removing checks from a seed already hosted on a server requires a new generation;
installing an APWorld does not edit that server's existing seed.

## Direct stat gains

New generations use the YAML dictionary progressive_stat_gains. Each of its
six rows (hp, stm, str, dex, vit, luck) contains nine DIRECT gains,
not percentages. Receipt bands are 1–4, 5–9, 10–14, 15–19, 20–24, 25–29, 30–34,
35–39 and 40–44. The fifth receipt already uses the second value. Each gain is
added to the previous total; earlier gains are not recalculated at a new band.
Decimals round once to the nearest integer, ties upward. Negative gains are
not allowed. All six rows of nine gains are mandatory; empty tables are rejected.

The starting stats remain separate. With defaults 200/200/10/10/10/10 and 44
copies of EACH corresponding progressive, the totals are 28070 HP, 332 STM,
526 STR, 526 DEX, 237 VIT and 89 Luck. Configured item quantities still apply;
the table does not automatically add 44 copies to the pool.

Mastery and boss equipment rules use the same cumulative calculation as the
client/native player views. Death Bag, Skill Slots, Rage Gauge, native levels
and the 44-copy maximum retain their existing behavior. Matching new DLL and
APWorld are required for these curves. Restart and generate a NEW run to use
them. New runs use tracker stat_gains_schema=2. Earlier runs are intentionally
unsupported: generate a new run after updating. The six fixed base-stat gain
options have been removed; the three fixed capacity gains remain available.

## Reach Floor 51

Select `goal: floor_51` in a NEW generation to include the Wednesday route
through floors 41–50 and finish when you enter floor 51. Defeating Taro alone
does not complete this goal. Floor41 requires Taro feasibility. Floors42–45,
46–49 and50 use the three requirements listed above; all previous gates must
also be feasible. Every branch on the same floor shares the same threshold.
The 51F goal inherits the final50F requirement. An inaccessible lower gate
cannot be bypassed through another branch to mark higher floors reachable.

This adds first-visit checks for the 32 Wednesday rooms and aggregate Hater
checks for the 41–50 band. There are no per-room Hater checks, Screamers
or AP shop checks in that band. The existing Red/Silver/Gold chest quotas also
apply to the41-50band. Its merchants keep
their native behavior. Existing checks below 41F retain their usual rules.

| Option | Default | Meaning |
|---|---:|---|
| `hazama_hater_checks` | 100 | Hater checks in floors 41–50; 0–10000 |
| `hazama_hater_check_chance` | 25 | Chance in percent for each observed Hater death; 1–100 |
| `hazama_hater_pity` | false | Guarantee a check after `ceil(100 / chance)` deaths without a check |

The Hater pity counter is independent of Screamer pity, resets on success and
persists across reconnects. Observation of the death is sufficient; a direct
player kill is not required. A completed quota cannot award more checks.

For this goal, 5-star basic materials are normal resources and 6-star materials
are rare resources. The latter include **Carbon Fiber (6-star cloth)** as well
as Aluminum Alloy 9048, Beryllium Copper, Special Steel, Biofuel and Snake Wood.
Cloth 1–5 keeps its existing availability rules. Faction metals reach rank5
(Purple) for goal51, using the same faction_metal_checks quantity for each faction.
These are native suffix6IDs; special44CE/Forcemen metals are excluded. UT checks the actual material witness rooms and
their floor gates. A material stays reachable when any of its other rooms is
reachable. The aggregate41–50 Hater quota is farmable from any reachable HZM
room, including41F; its locations are not assigned artificially to50F.

Progressive Floor remains limited to floors 1–40, with no additional copies
required for 41–51. ShopSanity also remains limited to its existing merchants
below 41F. Older seeds retain their catalogue and tracker options; installing
this build does not add the new goal or checks to an already generated run.


## Upper chests and Purple faction metals

New generations use hazama_schema2. Existing chest quotas apply to floors41-50;
old first40addresses stay unchanged. Upper chest addresses use a separate block
to avoid color/band collisions. Natural placed chest witnesses only; no skill or
enemy drops assumed. Red/Silver use positive floor placement quotas; Gold uses
the nine positive-Gold-rate Wednesday rooms. Purple faction metals require any
of those Gold rooms to be reachable, under the same42/46/50floor and gear/stat
gates. No Forcemen witness is used. A possible spawn is not a guarantee per visit.

Old hazama_schema1seeds retain their previous check list and original tracker
rules. Generate a NEW run for the added locations and use the matching updated
DLL/APWorld pair. Existing first52material ordinals remain stable; four Purple
metals append at53-56. Material pickups remain consumed even after their quota
is exhausted; no material is inserted into the inventory.

## Tengoku goals101..451 (R358)

Goals floor_101/floor_151/floor_201/floor_251/floor_301/floor_351/floor_401/
floor_451 complete on actual arrival, not on Taro death or a kill quota. Four
new controls tengoku_hater_checks and tengoku_red/silver/gold_chest_checks
apply independently to every50-floor band51-100,101-150,...401-450. Defaults
100/30/15/3. Hater chance/pity reuse hazama_hater_check_chance/hazama_hater_pity;
Hater streaks and quotas are independent in each band. No per-room Hater or
new visit checks are introduced above50. First40 shops/Floor and41-50quotas
remain separate. Default goal remains Taro.

TEMPORARY user policy: allnewTengoku checks/goals are reachable in the tracker
exactly when existing51reachability is satisfied. No newstat/gear thresholds
above51. Earlier41-50route requirements stillapply. No assumption of a native
spawn probability or precise per-floor resource geography is asserted by this
provisional tracker policy.

Goal101makes base-material6star normal quota and7star rare quota; goal151+
makes7star normal quota. Includes Aramid Fiber7. Faction Orange6unlocks with
goal101, Platinum7with151+, using existing factionmetalquota. No8star or44CE
metals. Existing56material identities remain stable;14append at57..70.

New tracker tengoku_schema1/policy carries these controls, preserving earlier
compatible seed catalogues/journal fingerprints. A NEWgeneration is required
for newgoals/checks. Deploy updated DLL/APWorld together. Native map evidence
is the exact401normalS_HVNmaster_floor rows51..451, not NeoHVN_FLR_R routes.

## First visits in Tengokumon (R360)

New generations add exactly one first-visit location for EVERY floor51 through
the selected goal INCLUSIVE:goal51adds1,101adds51,151adds101,...451adds401.
Names are `51F Tengokumon - Visit` etc, identified by the exact native floor/area
IDs, not translated display text. No per-room Hater checks are introduced.

Allnewvisits use the same cached51readiness as existingTengokuchecks; noadditional
upperdifficultygates. Normal goal arrival also records its own visit check in
the same durable event. Server confirmations/journals prevent duplicate checks
after reopening or reconnecting. Native capture now observes allnormalHVNarrivals
and keeps534dedupentries(101legacy+32Hazama+401Tengoku), with unchanged queue
backpressure/session/owner guards. No materialpickup code/table/identity changed.

Optional tracker`tengoku_visit_schema:1` versions this new catalogue. Older
compatible seeds restoremarker0and retain their originalcheck lists and journals.
A NEWgeneration and matching DLL/APWorld are required to obtain these checks.
Existing75YAMLoptions/defaults remain unchanged. Native S_HVNmap support remains
51..451; Neo routes are excluded. No newhook/address or originalsave modification.