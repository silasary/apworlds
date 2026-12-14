# Phantom Blade Zero

## What does randomization do?

Pickups, chests and key items across the world become checks. Each check normally holds
the item you would find there; in a multiworld those items are shuffled between games.
Categories (equipment, treasures, amber/blackstone, keys and quest items, reforge talismans,
readings, materials) can be enabled individually in the YAML.

## Which items can be sent to other worlds?

Weapons, accessories, accessory fragments, medicine bottles, treasures, keys/quest items,
amber, blackstone, reforge talismans, readings and materials, depending on the enabled categories.

## What is the goal?

Complete the game. The client has to report the goal when the final event is reached.

## Items that open passages

Key items, cranks, levers, quest items and seven phantom weapons (Brutal Axe, Shachi Hook, Jin Gua, Lion Head,
You Long Tou, You Long Cha, Tiger Cannon) are needed to progress. The game completes its quests when such an item is picked up
in the world, so a copy given by Archipelago would not work. With `gating_items: locations_only` (default) you always keep the
original item, and the places where you find them are checks that send items to other players.

## Logic

With `logic: story_order` the generator knows the order of the areas and which items are needed to leave each one
(Weeping Creek Valley, Crimson Forest, Village of Lu, Pangzhen, Mandate Encampment, Meigu Lake, Mountain of Imprisonment,
Mirage Estate, Mount Soulrend). When the gating items are fully shuffled (`gating_items: local` or `anywhere`) every requirement applies.
When they stay at their original location (`vanilla`, `locations_only`) only the requirements that cannot create a loop are used.
The game itself is never restricted. Several rules come from player-provided guides and are not verified in game.

## Current limitations

The vanilla item of a picked-up
check is still given by the game; received items are added on top of it.