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
  the coffee and fruit ones are still in the item pool. With *Robot Vacuum Count* 0, the robot skills have no checks or items.
- **Rooms are items:** each door opens with its room's *Access* item (e.g. *Waiting Area Access*). The key board in
  the Playroom sells nothing; access only comes from the multiworld.
- **Ball vents and day clocks:** unlocking each of the 9 vents and 9 clocks. Each is its own item.
- **Finds:** picking up each of the 14 furniture collectables (furniture becomes filler). Optional: the 20 sparrows.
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

## Entrance Rando

With *Entrance Rando* on (off by default), the Playroom's six side doors lead to different rooms than usual, and a
room's own door leads back to the door you came through. The big front door isn't shuffled. Each door's key is named
after the door instead of a room (*1st Door on the Right Unlock*, *2nd Door on the Left Unlock* and so on), and logic
follows where each door leads.

## Multiplayer

Up to four people can play one Archipelago slot together over Steam. They need to be Steam friends of the host, own
the game, and have the same version of the game and of this mod.

1. The host connects to Archipelago, loads their AP save and presses **F7**, then **Host a game**.
2. Everyone else starts Playrooms, presses **F7** at the main menu and picks **Join**. They don't connect to Archipelago.

Everyone shares the host's world: balls, ball pits, cash, items, checks, days, robots, charging stations and ball
vacuums. When someone starts a new day, everyone moves to it. Most traps hit one random player; the Lights Out Trap and
incoming Death Links hit everyone. If anyone is caught in normal mode, everyone goes back to the host's last save and
one Death Link is sent.

## Hotel Room Locks

With *Hotel Room Locks* on (default), each of the Hotel's 56 rooms has a locked door. Its key is an item named after
the room's door number (*Hotel Room 684 Key*), and picking up every ball in the room sends *Hotel: Clean Room 684*.
The Hotel swaps its rooms around every morning; the door number, the lock and the balls all move with the room. A
locked door rattles and tells you which key it needs. The hallways and lobby only need Hotel Access, so about a third
of the Hotel's balls are reachable without any room key; Hotel % checks above that need the keys of rooms holding
enough balls. Room 16 holds the Television, so cleaning it (and the Television itself) also needs Crouch.

Every seed puts the Abstract Sculpture and Sparrows 1, 5, 9 and 20 in five hotel rooms of its own, with or without
the locks. They stay in that room when the Hotel swaps its rooms, and the spoiler log lists the room numbers.

## School Classroom Locks

With *School Classroom Locks* on (default), the doors of the School's three classrooms stay shut until their key
arrives: *Classroom Near Entrance Key*, *Classroom Near Ball Vent Key* and *Projector Classroom Key*. Picking up every
ball in a classroom sends *School: Clean [Classroom]*. The hallways only need School Access; School % checks above
what they hold need the keys of classrooms holding enough balls. Sparrow 15 sits in the Projector Classroom.

## Office areas

With *Office Locks* on (default), invisible walls also close off three parts of the Office:

- **Office: Front Cubicles Unlock** opens the doorway to most of the Office (26,920 balls, the Feeding Bowl, Desk
  Plant and Sparrows 7 and 8). The other two areas are past it, so they need it too.
- **Office: Back Cubicles Unlock** opens the back cubicles (9,215 balls).
- **Office: Elevator Hallway Unlock** opens the elevator hallway (6,307 balls, the Tall Plant and Lexi the cat).

The open strip by the entrance holds 7,558 balls. Lexi has two checks: *Find Lexi the cat* (get close to her) and
*Pet Lexi the cat*.

## Robo Rave and Photosensitive Mode

Once you have all 8 Robot Vacuums, leave them all out in the same room, close together and with open floor around
them, when the day ends. The next morning they stand in a circle, and scatter when they notice you. Do it again and
on a later morning they take you to their disco, which sends *Robo Rave*. The location is only in seeds with a Robot
Vacuum Count of 8, and logic only asks for the 8 robots.

The disco has flashing coloured lights. *Photosensitive Mode* (off by default) stops the robots from ever gathering
and leaves *Robo Rave* out of the seed. It doesn't change any other lights or effects.

## Robot Slot Names

With *Robot Slot Names* on (off by default), the Robot Vacuums carry the names of other slots in the multiworld, picked
at random for the seed, on their status display and in their speech bubbles. With fewer than 8 other slots, the last
robots keep their own names. Their voices are recordings, so lines that say a renamed robot's name are shown without
sound; everything else they say is still spoken.

## Susanne Trap

Susanne appears behind you and follows you for 20–30 seconds. For the first 3 seconds she only tells you to stop
running. After that, walk and she keeps her distance; sprint and she rushes
you and catches you (a normal death, which sends a Death Link if that's on). In cozy mode she only follows, keeping up
with you.

## Weeping Puppet Trap

The Weeping Puppet (the one the Office phone sends when nobody answers it) appears in front of you, in whatever room
you're in, for 20–30 seconds. It never appears closer than 7 m and stands still for its first 2 seconds. It only moves while you're not looking at it, and if it reaches you it catches you (a
normal death, which sends a Death Link if that's on). In cozy mode it follows you but never catches you.

## Poolroom pools

With *Poolroom Locks* on (default), invisible walls close off three parts of the Poolroom until their item arrives:

- **Poolroom: Left Pool Unlock** opens the left pool (5,066 balls and the Telescope).
- **Poolroom: Centre Pool Unlock** opens the centre pool (2,843 balls).
- **Poolroom: Upper Hallway Unlock** opens the upper hallway (8,956 balls and the Armchair).

The rest of the Poolroom (13,135 balls) only needs Poolroom Access. Each Poolroom % check needs that many balls
from the open part plus the unlocked areas. The walls stop balls too, Ball Pick Up never takes balls from a closed
area, and the Poolroom Rainbow Ball never lands in one. The slides don't work while the centre pool is closed,
so you can't slide into it and get stuck.

## Backroom vent area and doors

With *Backroom Locks* on (default), an invisible wall and two locked doors close off parts of the Backroom until their item arrives:

- **Backroom: Vent Area Unlock** opens everything past the wall to the east (6,159 balls, the Ball Vent, the Day Clock, the
  Coffee Table and Sparrow 10).
- **Backroom: 1st Door Unlock** opens the door nearest that wall (12,401 balls, Sparrow 11 and the crawl space to the
  Three-Seat Couch, which also needs Crouch).
- **Backroom: 2nd Door Unlock** opens the door past the 1st one (8,982 balls and Sparrow 18), so it needs both.

The rest of the Backroom (7,458 balls) only needs Backroom Access. The Backroom Door Behind and Backroom Door Fingers scares are
in logic with the 1st Door Unlock.

## Waiting Area hallways

With *Waiting Area Locks* on (default), invisible walls close off three hallways of the Waiting Area until their item arrives:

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
respawn. Traps that arrived after the save aren't repeated.

## Logic notes

- The Television collectable (Hotel) needs Crouch. The Three-Seat Couch (Backroom) needs Crouch too.
- Every collectable needs its room: the Gramophone (hidden room in the Waiting Area), the Coffee Table and Three-Seat
  Couch (Backroom), and the Wall Clock, Copper Icosahedron, Sparrow 15 and Sparrow 21 (School).
- With Hotel Room Locks, the Abstract Sculpture and Sparrows 1, 5, 9 and 20 each need the key of the room they're in.
- Sparrow 4 sits over Ball Pit 6 but can be grabbed from the start, so it has no requirements.
- A room's 100% check needs every Ball Vent in that room (Waiting Area 1, Backroom 1, Poolroom 1, School 1, Office 1, Hotel 4). The Playroom has none.
- Money is one per ball. Purchases are in logic once the rooms you can open hold enough balls to pay for that purchase and every cheaper one.
- Skill slots need money, their tool and earlier levels (no room requirements). Shop slots keep their vanilla unlock rules (room access, tools, full pits), except room requirements for removed rooms.
- No ball pit is in logic until you have level 1 of any three hand upgrades (Quick Hands, Big Pockets, Quick Grab,
  Vacuum Collect, Long Arms, Ball Magnet). The *Start With Hand Upgrades* option gives you those six levels
  at the start instead.