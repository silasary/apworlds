# AP_Bo Setup

1. Put `apbo.apworld` in your Archipelago `custom_worlds` folder.
2. Generate a template from the Launcher ("Generate Template Options") and edit `AP_Bo.yaml`.
3. After generating and hosting, open **AP_Bo Client** from the Launcher and connect.
4. Use the **AP Bo** tab: click a table, click a card, then click a build pile. To end your
   turn, click a hand card, then one of your discard piles.

Commands also work in the console: `/tables`, `/play <n>`, `/show`, `/p <src> <build>`,
`/discard <hand> <pile>`, `/hint`, `/undo`, `/auto`, `/autogame`, `/autostock`,
`/mulligan`, `/wild`, `/forfeit`, `/status`, `/store`, `/buy <n>`.

For `/p`, the source is `h1`-`h11` for a hand card, `s` for your stockpile, or `d1`-`d4` for a
discard pile. Example: `/p h2 3` plays your second hand card onto build pile 3.