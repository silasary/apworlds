# 1.7.0

## UPDATES / FIXES

### Init.py

- Removed redundant imports
- cleaned up static methods
- lists to module level constraints
- class atrributes changed to self level (to avoid multi drg player issues)
- seperated generate early starter item function for readability
- changed from some accidental python random to archipelago random (as intended)
- Region creation simplified (on this end)
- item classification simplification
- starting items and create items condensed for generation time
- moved a lot of prefill functions and rules settings to proper locations
- fill_slot_data was optimized
- shop items auto hint if on in the YAML

### Regions.py
- condensed and removed sets
- changed create regions to use world instead of array
- all rules moved to top for generation with combiner
- removing locations now happens first
- condensed over 150 region entries into shorter nested loops
- Gold Rush and Hunter mode given 25/50/75/100% spheres for logic
- Fixed Gauntlet logic errors with gauntlet stages and 1/10 stage mixup in rules
- Added sanity check to make sure more locations dont end up in multiple regions in the future

### Locations.py
- updated removed_locations and rng
- removed locations trim moved and minimized

### Rules.py
- Brand new :D
- basicaly moved from pre_fill to here instead (proper format)

### Items.py
- Fixed victory item value

## NEW CONTENT

### Formatting
- New apworld version format is 1.X.Y where X is the DRG season number and Y is the subversion for edits per season

### Safety / Setup Help
- Added rejection box if folder is not set, is set wrong, or has updated
- Force user to pick the correct folder for FSD/Mods or pesters them about it
- Hints not update as they come in so you can check them in game more readily

### Mod.io Mod Changes
- Added guard against changing classes or weapons after selecting a mission (relocks pod if invalid selection)
- Added better perk checker for forcing perks on players
- modified perk system to accomodate new perks