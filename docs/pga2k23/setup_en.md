# PGA TOUR 2K23 setup

Use Archipelago 0.6.8 or later and a copy of PGA TOUR 2K23. Generate a template from Launcher after installing
the world.

## Joining a multiworld

1. Use a player YAML named Golfer.yaml for the Golfer slot. Send the generator that YAML and pga2k23.apworld.
   Use one YAML per slot.
2. Both the generator and player install the same world using Launcher > Install APWorld. Restart Launcher with
   one copy installed. Existing 0.3.1 combined-goal rooms can continue.
3. Open PGA TOUR 2K23 Client. Connect to the host's address and port with slot Golfer and the room password if
   required. Do not host a separate room.
4. Select local stroke play. Use the suggested course on the card, or agree on a local substitute if
   unavailable. Use holes 1–9 for front_nine and holes 1–18 for full_round. Start a fresh round when the round
   counter advances.
5. For automatic scoring type /watch at the first tee and verify the profile and course before typing /auto.
   Repeat each round. Use /unwatch to stop. If entering manually, enter each hole's score relative to par, then
   click Record score. On a par 4, three strokes is -1, four is 0, five is 1. Never enter your running total.
   Wait until the next hole appears. Entries are final.
6. The Tournament and FedEx Cup tabs show live scores and standings. Schedule shows courses and cumulative pass
   requirements. Commands include /card, /schedule, /score -1, /received and /finish.
7. Click Submit victory when the goal is won. Confirm the server announcement. Rejoin the same room and slot to
   resume. Wait for Saving to clear before exiting. Use one active client per slot. Score history is stored as
   shared Archipelago room data and depends on the host retaining the room save.

### Reconnecting and offline holes

Reconnect to the same room and slot. Check /card first. Use /watch or /watch 1234 with your profile suffix.
If the saved course and earlier scores match, compare the proposed holes with your current round.
Only type /catchup if every proposed hole belongs to that round. Old rounds can have the same course and scores.
The client rereads the card before submission. Run /watch again before /auto. For substitutes or missing saves,
enter outstanding holes manually. If a save times out, reconnect and verify the next hole before retrying.
One client per slot is essential because concurrent writes can conflict. Only scores go into room history.
Do not share your profile file. Automatic scoring needs read access to the local Documents folder.

## Reporting problems

Open an issue at https://github.com/baileyfcross/Archipelago/issues with the client log, your YAML and the
room's Archipelago version.