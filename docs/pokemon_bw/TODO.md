# Important stuff

for 0.5.0 branch:
- update option guides with b2w2 backport stuff
- check whether encounter plando still works with encounter logic rework
- small change in route 3 connections
- undella bay fishing logic

apworld
- fuzz it from time to time again
- specialized unittests for rando modifiers
- correlate mods in move data rando not working? => Special unit test cases
- Keep levels and amount still broken, see unittests
- black city map id needs to be changed for tracker, because 0 is bad
- progressive power modifier "resets" halfway through
- snippet disassembler for script disassembler
- rare encounters threshold for logic, default at 8
- switch from ndspy to apnds
- more npcs onto the aphone

rom
- trainer flags setzen lassen wo es in den scripts fehlt und dann besiegte trainer IDs ins datastorage
- remove once-per-day access to the riches

both
- fill more funny dialog

# Not urgent

- gym leader scripts control traded obedience level?
- wingull grams overworld item not disappearing
- extended location hint for challenge rock
- a way to check whether map or fly menu is opened, used for switching to ow map in UT
- Running shoes as an item, making mom cutscene on route 2 a check
- regional and national pokedex as items, making both juniper giving dex cutscenes checks
- reload_key_items sometimes has index out of range error
- items receiving in client has rare cases of recursion errors
- make client use static game data pointers
- turn plugin options into actual options (can you even add more options after initial class creation?)
- import plugin packages and classes while the main apworld itself is getting imported
- any options with custom code should bundle error messages instead of raising immediately
- add nested randomness to plando values
- dex syncing between clients playing the same slot
- some option with encounter chances
- rom script changes, some to comply with regions rework:
  - inject item receiver into code that executes AP menu script
  - Go Home button (only after all rom changes listed below are implemented)
  - ############################
  - various events force-teleporting you should be removed
  - cheren+bianca after ghetsis in nuvema town are set to in front of the lab if not triggered immediately
  - move striaton gym guide a bit south
  - move rumination field rocks a bit
  - waking up the desert resort statues says "It was a Darmanitan" -> Change to actual pokemon name
  - relic castle 1f worker send both ways
  - relic castle worker that sends you back down to sand filled room once you reached that at least once
  - relic castle chased grunt running towards all entrances
  - driftveil cheren and clay scene talking as alternate trigger
  - add more clerks to driftveil gym entrance
  - cold storage container blocking line of new grunts until triggering cheren in building near container
  - add traffic cones to mistralton gym entrance
  - both icirrus city scenes by trigger
  - dragonspiral rocks inside, cleared after bryce fight
  - fix route 9 infielder script
  - add rocks to challengers cave entrance
  - remove giant chasm warps to snow
  - opelucid juniper by trigger
  - triggers in badge gates that push you down
  - remove closing doors in league
  - add rock on landing stage that is cleared exactly when champion room is messed up
  - some way to still get back to landing stage from champion room after champion room is repaired

# Single reports, cannot recreate, need to wait for more reports

- not receiving key items?
- scientist nathan no text after battle?
- ranger claude talking french after battle?
- Some hidden items are not checkable immediately?
- grunt in pinwheel forest with vanilla dragon skull not talking anymore after obtaining the dragon skull
- stone grunts not disappearing?
- sequence break problem with npcs not moving, see channel
- incredibly low catch chances? idk how that could be related to the apworld in any way
- plando items having issues? plandoing basic badge into abyssal ruins sometimes raises fillerrors about this item not being placeable
- liberty garden blackscreen
- one case of goal not triggering reported in sync
- master ball seller not showing up again?
- too many pokemon for a trainer written into patch file
- frequent white screens in player room
- loot sack grunts broken? apparently not moving even after beating lenora
- wild pokémon with forms apparently check all forms immediately?
- route 17 trainer apparently vanilla levels despite distance and sphere scaling
- palex report of mesprit being caught but never put into datastorage for tracker

# Spreadsheet and sync bugs list because I don't know where else to put them

- https://docs.google.com/spreadsheets/d/1nTE-zLKvLuS_o0_4VnhBtydn03_-O1f130813sLqzuY/edit?gid=0#gid=0
- https://docs.google.com/spreadsheets/d/1N6PfSe9zIasQOXFInW-dh5KCmem-PrmYzQROAqqA0SA/edit?gid=0#gid=0