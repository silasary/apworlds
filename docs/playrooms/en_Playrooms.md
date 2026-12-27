# Playrooms

## What does randomization do to this game?

Every purchase and milestone sends a check instead of giving its vanilla reward:

- **Rooms:** collecting each *Room Percent Step* % of a room's balls (Playroom, Waiting Area, Backroom, Poolroom, School, Office, Hotel).
- **Ball pits:** filling each of the 8 ball pits. The vanilla pit rewards (Sprint, Coffee Machine, Crouch, Fruit Basket) are items.
  Each room after the Playroom also needs one more copy of both Progressive Longer Days and Progressive Slow Blackout,
  in door order (Waiting Area 1, Backroom 2, Poolroom 3, School 4, Office and Hotel 5; only rooms in the seed count).
  Crouch is needed for the Backroom's checks above 80% and the Hotel's above 95%, since their last balls are in spots you have to crouch into.
- **shop.exe:** every tool purchase (Flashlight, Push Broom, 3 Ball Vacuums, Hand Vacuum, Scanner, 3 Charging Stations, 8 Robot Vacuums).
- **skills.exe:** every level of every skill, except the four coffee and fruit skills (Coffee Strong Brew, Coffee
  Special Blend, Fruit Fresh Picked, Fruit Mixed Basket), which have no checks. Skills come back as *Progressive* items;
  the coffee and fruit ones are still in the item pool.
- **Rooms are items:** each door opens with its room's *Access* item (e.g. *Waiting Area Access*). The key board in
  the Playroom sells nothing; access only comes from the multiworld.
- **Ball vents and day clocks:** unlocking each of the 9 vents and 9 clocks. Each is its own item.
- **Finds:** picking up each of the 14 furniture collectables (furniture becomes filler). Optional: the 20 sparrows
  (with *Hotel Room Locks* on, the 4 Hotel sparrows have no checks, since which rooms hold them changes).
- **Scares (optional, *Scaresanity*):** the first time each horror event happens to you. *jumpscares* covers being
  caught by the night monster (Grip, Fall, Behind), the Weeping Puppet and Susanne (hall monitor, office): 6 locations.
  *horror_cues* covers 81 smaller horror events plus the 8 ball pit watchers: 89 locations. Off by default, and
  never in the cozy game mode.

Buying something in game never gives you the vanilla item; it only comes from the multiworld.

Filler items are Cash Bundles, Bonus Balls (fill 10% of the empty space in your carried balls, rounded up; the
hand vacuum tank is not touched), Coffee Breaks, Fruit Snacks and **Ball Pick Ups**. A Ball Pick Up
takes 20 balls from a random room and drops them into the ball pit the game would fill next; they pay out and
count toward room % and pit checks like balls you deposited yourself.

## What is the goal?

Configurable: fill the final pit, fill all pits, fill X pits, collect X% of all balls, or **Rainbow Hunt**.

## Rainbow Hunt

With the *rainbow_hunt* goal, one ball in each of the seven rooms is a **Rainbow Ball** that slowly cycles through
colours. The seed picks which part of each room it's in (the open part, or one hotel room, classroom or walled-off
area, each equally likely), and the mod puts it at a random spot there. Picking it up sends a check (*[Room] Rainbow Ball*), and you win
once you've collected *Rainbow Balls Required* of them (1-7, default 5). Every room stays in the seed, and a toast
reminds you when you enter a room whose Rainbow Ball you haven't found yet. If *Ballie Required for Goal* is on,
the goal still needs Ballie too.

Rainbow Hunt adds one item, the **Rainbow Scanner Mod**. Once you have it, the scanner outlines a Rainbow Ball in gold
and plays the shop's purchase sound when its wave reaches one; before that the scanner works as normal. The Rainbow
Balls in the Backroom, Poolroom, School, Office and Hotel need the Scanner and the Rainbow Scanner Mod in logic
(the Backroom's and Hotel's also need Crouch). A Rainbow Ball in a hotel room, classroom or walled-off area also needs
that key or unlock. The Playroom and Waiting Area ones need nothing extra.

Rainbow Hunt needs Playrooms 1.0.5 or newer.

## Only the rooms the goal needs

Each seed keeps the Playroom plus random rooms until they hold enough balls for the goal, and then one more room.
Rooms earlier in door order need less, so they're picked more often (the Waiting Area most, the Hotel least).
The other rooms leave the seed completely: no Access item, no room % checks, and none of their vents, clocks,
furniture or sparrows. Their doors stay shut. Pits the goal doesn't need (e.g. pits 6-8 for a 5-pit goal) are
removed too, together with shop and skill slots that need those pits filled.

skills.exe never waits for a room: every skill level only needs money, its tool and the levels before it.
shop.exe slots that the game ties to a removed room's door are kept; the mod lifts that door requirement. If the kept rooms don't hold enough balls to pay for every purchase at your *Price Scale*, prices
are lowered automatically until they do.

*Early Hand Vacuum* can force the Hand Vacuum into sphere 1, either anywhere in the multiworld or in your own world.

## Skill strength

*Skill Progression* `vanilla` (default) makes each skills.exe level as strong as in the normal game. `boosted` makes
every level re-add all earlier levels' bonuses, so upgrades grow much faster (Big Pockets 50 -> 100 -> 250 -> 550
instead of 50 -> 100 -> 200 -> 350).

## Buffs

Coffee Break and Fruit Snack items wear off after *Buff Duration* seconds (180 by default) with *Buff Duration
Mode* `seconds`, at the end of the in-game day with `end_of_day`, or never with `permanent`. With `skills` they work like the
coffee machine and fruit basket: their length (and coffee's strength) follows your Progressive Coffee Strong Brew,
Coffee Special Blend and Fruit Fresh Picked levels. Each buff has its own timer.

In every mode except `skills`, Coffee Strong Brew and Fruit Fresh Picked aren't randomized: they have no items or
checks, and skills.exe sells them normally (they then only affect the real coffee machine and fruit basket).

## Scare Trap

The Scare Trap makes one of the scares in the room you're standing in appear, picking one you haven't seen yet
when it can. Most of them wait until you look away or turn around, so keep moving. If your room has none, it
uses one close to you instead. Like any scare, it sends that scare's check if Scaresanity is on. It isn't in the pool in cozy mode.

## Scares

Scares happen at random, a few per in-game day, and some only at night or in one spot. A full playthrough
usually shows only a fraction of them. *Scare Items* decides what they can hold: **filler_only** (default) puts
only filler and traps there, so nobody waits on a scare. **any_item** lets them hold anything, which can leave
players stuck for a long time. Scares whose room isn't known yet (the "Cleanroom" ones) are always filler only.

## Ball colours

*Ball Palette* recolours every ball (cosmetic only): the game's own colours, a theme picked by the randomizer,
completely random colours, or a named theme (pastel, neon, sunset, ocean, forest, candy, monochrome, autumn,
galaxy, retro, rainbow, ice, fire, halloween, festive, earth, royal, bubblegum, toxic, vaporwave).

## Ballie

Ballie, the mascot on the in-game computer, is an item. Until it is received he does not appear at all: not on
the desktop between days, not on the lock screen, and his Locker (the costume program) stays hidden. Costume
unlocks still count in the background. With *Ballie Required for Goal* on (the default) the goal is only sent once he has been received; turned off, he is a filler item and the goal does not need him.

## Equipment colours

*Equipment Colors* recolours the robot vacuums, charging stations, ball vacuums and the hand vacuum (cosmetic
only). Every copy gets its own colour, and a seed always uses the same colours. *random_colors* picks random colours;
*match_ball_palette* uses the seed's ball palette; *vanilla* keeps the game's own colours.

## archipelago.exe

The in-game computer gets an **archipelago.exe** program (desktop icon and Start menu) while you're connected on an
AP save. Its tabs show your progress toward the goal, which rooms you have access to (and how much of each is
cleaned), the equipment and upgrades you've received, and every randomized skill's levels.

## Hotel Room Locks

With *Hotel Room Locks* on (default), each of the Hotel's 56 rooms has a locked door. Its key is an item named after
the room's door number (*Hotel Room 684 Key*), and picking up every ball in the room sends *Hotel: Clean Room 684*.
The Hotel swaps its rooms around every morning; the door number, the lock and the balls all move with the room. A
locked door rattles and tells you which key it needs. The hallways and lobby only need Hotel Access, so about a third
of the Hotel's balls are reachable without any room key; Hotel % checks above that need the keys of rooms holding
enough balls. Room 16 holds the Television, so cleaning it (and the Television itself) also needs Crouch.

## School Classroom Locks

With *School Classroom Locks* on (default), the doors of the School's three classrooms stay shut until their key
arrives: *Classroom Near Entrance Key*, *Classroom Near Ball Vent Key* and *Projector Classroom Key*. Picking up every
ball in a classroom sends *School: Clean [Classroom]*. The hallways only need School Access; School % checks above
what they hold need the keys of classrooms holding enough balls. Sparrow 15 sits in the Projector Classroom.

## Office areas

Invisible walls also close off three parts of the Office:

- **Office: Front Cubicles Unlock** opens the doorway to most of the Office (26,920 balls, the Feeding Bowl, Desk
  Plant and Sparrows 7 and 8). The other two areas are past it, so they need it too.
- **Office: Back Cubicles Unlock** opens the back cubicles (9,215 balls).
- **Office: Elevator Hallway Unlock** opens the elevator hallway (6,307 balls, the Tall Plant and Lexi the cat).

The open strip by the entrance holds 7,558 balls. Lexi has two checks: *Find Lexi the cat* (get close to her) and
*Pet Lexi the cat*.

## Susanne Trap

Susanne appears behind you and follows you for 20–30 seconds. For the first 3 seconds she only tells you to stop
running. After that, walk and she keeps her distance; sprint and she rushes
you and catches you (a normal death, which sends a Death Link if that's on). In cozy mode she only follows, keeping up
with you.

## Poolroom pools

Invisible walls close off three parts of the Poolroom until their item arrives:

- **Poolroom: Left Pool Unlock** opens the left pool (5,066 balls and the Telescope).
- **Poolroom: Centre Pool Unlock** opens the centre pool (2,843 balls).
- **Poolroom: Upper Hallway Unlock** opens the upper hallway (8,956 balls and the Armchair).

The rest of the Poolroom (13,135 balls) only needs Poolroom Access. Each Poolroom % check needs that many balls
from the open part plus the unlocked areas. The walls stop balls too, Ball Pick Up never takes balls from a closed
area, and the Poolroom Rainbow Ball never lands in one. The slides don't work while the centre pool is closed,
so you can't slide into it and get stuck.

## Waiting Area hallways

Invisible walls close off three hallways of the Waiting Area until their item arrives:

- **Waiting Area: Left Hallway Unlock** opens the left hallway (2,379 balls and Sparrow 16).
- **Waiting Area: Centre Hallway Unlock** opens the centre hallway (2,626 balls, Sparrow 3 and the Gramophone).
- **Waiting Area: Right Hallway Unlock** opens the right hallway (2,301 balls and the Bookshelf).

The rest of the Waiting Area only needs Waiting Area Access.

## Death Link

With Death Link on, a death from another player turns the lights out, like the Lights Out Trap (nothing happens
if it's already night). You send a death when you get caught in normal mode, or, in cozy mode, when you're locked
out of the office at night and sent back (at most once per night).

## Dying in normal mode

A death sends you back to your last save. Any items that arrived after that save are given to you again when you
respawn.

## Logic notes

- The Television collectable (Hotel) needs Crouch. The Three-Seat Couch (Backroom) needs Crouch too.
- Every collectable needs its room: the Gramophone (hidden room in the Waiting Area), the Coffee Table and Three-Seat
  Couch (Backroom), and the Wall Clock, Copper Icosahedron, Sparrow 15 and Sparrow 21 (School).
- With Hotel Room Locks, the Abstract Sculpture needs every hotel key, since the room it's in changes.
- Sparrow 4 sits over Ball Pit 6 and needs that pit filled (it leaves the seed when Ball Pit 6 does).
- A room's 100% check needs every Ball Vent in that room (Waiting Area 1, Backroom 1, Poolroom 1, School 1, Office 1, Hotel 4). The Playroom has none.
- Money is one per ball. Purchases are in logic once the rooms you can open hold enough balls to pay for that purchase and every cheaper one.
- Skill slots need money, their tool and earlier levels (no room requirements). Shop slots keep their vanilla unlock rules (room access, tools, full pits), except room requirements for removed rooms.
- No ball pit is in logic until you have level 1 of any three hand upgrades (Quick Hands, Big Pockets, Quick Grab,
  Vacuum Collect, Long Arms, Ball Magnet). The *Start With Hand Upgrades* option gives you those six levels
  at the start instead.