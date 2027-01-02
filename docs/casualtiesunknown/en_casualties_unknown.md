# Casualties: Unknown Archipelago

## Where is the options page?

The [player options page for this game](Casualties%20Unknown/player-options) contains all the options you need to configure and export a
config file.

## What does randomization do to this game?

Randomization is highly dependant on options and selected goal. The mod allows for Layers, Crafing recipes, Skills, Minigames, Limbs, Sawians, and more to be randomized. Goals range from getting to a set depth to getting each of the game's endings.

## Which items can be in another player's world?

- **Layer Unlocks**: Dependant on settings, this either gives access to the layer in the item name (indivdual), or the next layer down in the order (progressive).
- **Recipes**: Allows crafting of the recipe inside the item name. Blueprints become locations when Recipes are randomized. Toggleable in YAML.
- **Skills**: Increases the skill level in the item name by one. Transfers between runs. Toggleable in YAML.
- **Minigames**: Allows for the player to play the minigame (ex: lockpicking, keypad, bandaging) in the item name (individual) or all minigames at once (as one). Toggleable in YAML.
- **Limbs**: Upgrades the prosthesis on the limb in the item name by one. Toggleable in YAML.
- **Sawians**: Allows for the player to play as the Sawian in the item name. Toggleable in YAML.
- **The Brainchip**: Forces all runs to be unchipped unless the player this item. Toggleable in YAML.
- **Traps**: Various effects, from forced ragdolls to disfigurement to Mindwipe. Each is individually toggleable in the YAML.

## When the player receives an item, what happens?

A notification will appear on the center left side of the screen, notifying the player of what they have received. If the item directly changes gameplay (ex: trap, recipe, limb) it will take effect immediately.

## Using commands in game

The Archipelago mod turns the ingame debug console into a text client. At any time, press ` (QWERTY keyboard) to open the console to see the text client feed. Note that the console only stores 100 messages maximum.

The console also now has various new Archipelago-related commands.
- apdeathlink [severity]: Enables or disables DeathLink. 'kill' kills the Sawian. 'limbdamage' does a moderate amount of damage to a random limb.
- apchat [text]: Send a chat message to Archipelago
- aphint [item]: Alias for `apchat !hint`. Leave [item] empty for a hint status update
- aphintlocation [location]: Alias for `apchat !hint_location`
- aprelease: Alias for `apchat !release`
- apcollect: Alias for `apchat !collect`
- apcheat: Alias for `apchat !getitem`
- apalias [name]: Alias for `apchat !alias`
- aplang [file]: Change the mod's langauge to a different one. See the next section for more information
- apgift [inventorySlot] [Player]: Gift an item to another player. Must be enabled in the YAML for both players
- apreportbug: Opens a bug report in this GitHub repository. Optionally takes a screenshot as well
- apresetantispam: Clears local records of sent checks, allowing them to be sent again. Use this if a certain location isn't sending
- apsetskill: Forces Skillsanity's received skills to be a certain value. Use this if your skills desync from what you've actually received
- apfixquests: Forces Moodlesanity's questboard to refresh which checks have been sent. Use this if a quest didn't send properly