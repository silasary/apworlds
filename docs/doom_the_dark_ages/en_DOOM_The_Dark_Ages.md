# DOOM: The Dark Ages

Collect campaign rewards to send items across your Archipelago room. Other
players can send you weapons, shield abilities, upgrades and currency. Solo rooms
shuffle those items within your own campaign.

## Choose your campaign

Use the [player options page](../player-options) before generation. Choose how
many chapters you play and how they open.

**Linear** follows the original order. **Random Order** shuffles it.
**Chapter Access** opens chapters when you find their Access items. Finish
**Hellbreaker** to win. With Chapter Access, it opens after you finish the
other chapters or find its Access item if **Goal Chapter as Item** is enabled.

This version has the first 11 chapters: Village of Khalim, Hebeth, Barrier Core,
Sentinel Barracks, The Holy City of Aratum, Siege - Part 1, Siege - Part 2, Abyssal Forest,
Ancestral Forge, The Forsaken Plains and Hellbreaker.

**Chapter Count** goes from 6 to 11 and includes Hellbreaker, which always closes the route.
**Chapter Pool** lists eligible chapters by name or number. **Required Chapters** must be
in the pool. Your first chapter is always on foot.
**Route Balance** spaces out long chapters (Siege - Part 1 and The Forsaken Plains) and
vehicle chapters (Barrier Core and Aratum) in Random Order.

**Intended Logic Difficulty** sets the Combat Rating for chapter clears and Demonic Essences.
Starting equipment scores 23, or 15 with **Split Shield Saw Capabilities** enabled.
Ultra-Violence, the default, expects 15 for Village of Khalim and rises to 39 for Hellbreaker.
Hurt Me Plenty adds 4 and Aspiring Slayer adds 8. All three add 4 outside your starting
chapters. Nightmare skips the rating check.
Shield Block, each capacity level and each additional weapon class give 4 points.
Extra melee weapons and other usable shield abilities give 2 each.
Pick your difficulty and modifiers in the game. Tutorials stay off during the AP session.

**Starting Weapon Class** and **Starting Melee** default to Random. Each class
starts with its first weapon. The BFC stays in the pool. **First Build** favors
an upgrade for one of your two starting weapons in the first reachable checks
across the room. You always have the shield for traversal.

**Split Shield Saw Capabilities** is off by default. You start with Shield Block,
Shield Parry and Shield Throw Damage. Turn it on to shuffle all three into the pool.
With the split enabled, **Early Shield Block** favors Block in the first reachable checks.
Shield Charge, Shield Saw and Shield Recall Slam are separate items in both modes.
Parry works without Block. Block absorbs damage from ordinary hits.
Saw and Recall Slam need Throw Damage.

## Find rewards

Gold, Rubies, Wraithstones, weapon pods, life sigils, toys, codex pages, weapon skins,
Demonic Essence leaders, Mission Challenges, Sentinel Shrine purchases and Weapon Mastery
Challenges send checks to the server. Their rewards may belong to any player.
A trail of small gold piles is a single pickup.
The automap marks each Archipelago pickup with a `?` until you collect it.

**Add Secret Keys to Pool** is off by default. Pick up a Secret Key to open the secret door
in the same chapter. With the option on, the pickup sends a check and the key comes
from the room. Story keys stay local.

Progressive Health Upgrade and Progressive Armor Upgrade have five levels each. Each of the
six ammo types has its own upgrade with two levels, such as Progressive Shell Ammo.

Spend Gold, Rubies and Wraithstones from the room at the Sentinel Shrine. Purchases and
challenges show the item and its recipient. You receive upgrades separately.
The last upgrade unlocks the weapon's Mastery Challenge. Complete it to send a
check and keep the golden skin. **Mastery Requirements** sets repetitions to
Original, Half or Quarter, rounded up. For example, 150 becomes 75 or 38.

**Useful Shrine Rewards** and **Useful Mastery Rewards** reserve a percentage
of checks for useful or progression items, rounded up. Excluded checks stay
excluded. They default to 75% and 50%. Turn off **Mastery Progression** or **Mission Challenge Progression**
to keep progression items out of those checks. Mission Challenges start in chapter 4.

The generator reserves the full Shrine budget before rolling extra rewards.
**Currency Distribution** defaults to Concentrated. Balanced and Scattered
use more checks for smaller packs. **Extra Resources** adds 20% on top of the
Shrine budget by default. **Resource Profile** defaults to Balanced.
Lean favors small refills and Adaptive Ammo Cache. Generous favors larger
refills, power-ups and extra lives. **Filler Weights** overrides the profile.
**10 Gold**, **Gold Pouch (25 Gold)** and **Gold Pouch (50 Gold)** are filler.
**Royal Treasury (100 Gold)** is useful. All four add spending money.

Health, armor and ammo refills share the pool with **Life Sigil Reserve**,
**Shield Charge Boost** and **Melee Charge** for your equipped melee.
**Adaptive Ammo Cache** tops up the lowest ammo percentage among weapons you own.
**Berserk**, **Speed Boost**, **Onslaught**, **Sentinel's Blessing** and **Overdrive**
show **READY** outside combat. Up to three waiting power-ups activate per fight.

**Trap Percentage** replaces 10% of extra rewards by default. **Enabled Traps**
accepts Imp Trap, Soldier Trap, Lost Soul Delivery Trap, Shielded Reinforcements Trap,
Revenant Trap, Hell Knight Trap, Hell Surge Trap, Shield Jam Trap, Rusty Armor Trap,
Hell's Tempo Trap, Ammo Drain Trap and BFC Drain Trap. An empty list disables traps.
**Trap Safety** defaults on and holds traps for combat on stable ground outside boss fights.
Use **Filler Weights** and **Trap Weights** to adjust frequency. Zero excludes an item.

**DeathLink** shares deaths while you control the Slayer on regular difficulties.
Soft lets a life sigil protect you. Hardcore bypasses life sigils.
DeathLink stays off in Pandemonium and Ultra-Nightmare, and while you pilot the Atlan or the dragon.
**Deaths Before Sending** sends one DeathLink every so many local deaths. The default is one.
Use `/deaths_before_sending 3` in the client to change it during play. The HUD shows
checks found in your chapter and deaths left before the next send.

## Install and play

Read the [setup guide](setup/en) for requirements, installation and connection.
Connect with **DOOM The Dark Ages Client** from the Archipelago Launcher.

Each room only works with the version that generated it. Finish your current rooms before
updating. Game updates may need a matching mod update.