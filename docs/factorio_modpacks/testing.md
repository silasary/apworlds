# Factorio Modpacks end-to-end test

The end-to-end test discovers the registered Factorio modpacks and runs a separate end-to-end subtest for each one. By default, it tests every discovered pack. Set `FACTORIO_E2E_MODPACKS` to a comma-separated list of registered pack names to run only those packs. For each pack, it generates a seed, stages the enabled mods and mod settings from that pack's test-mod directory in a temporary directory, starts a local Archipelago server, and launches the Factorio bridge with a headless Factorio server. Any existing AP seed mods are replaced by the newly generated mod. A subtest passes after Factorio initializes with that mod and the local Archipelago server authenticates the Factorio client.

The test is opt-in because it requires a local Factorio installation and the mod archives in the configured test-mod directory. Each subtest uses temporary output, mod, configuration, save, and user-data directories, and terminates its local processes when it ends. It does not automate the graphical Factorio UI or a player joining the Factorio server.

Configure the executable and test-mod directory root, then run:

```bash
. .venv/bin/activate
AP_FACTORIO_E2E=1 \
FACTORIO_E2E_EXECUTABLE=/path/to/factorio/bin/x64/factorio \
FACTORIO_E2E_MODS_DIR=/path/to/factorio_mods/test_mods \
pytest -q worlds/factorio_modpacks/test/test_end_to_end.py
```

`FACTORIO_E2E_MODS_DIR` must contain a subdirectory for each tested pack, named after the pack's lowercase name. Each pack subdirectory must contain its test-mod `mod-list.json` and the files for its enabled non-built-in mods; for example, `test_mods/bob's/mod-list.json`. The test copies those mods and any `mod-settings.dat` into a separate temporary mod directory for each pack; it does not edit the source directories. To restrict the run to selected packs, set `FACTORIO_E2E_MODPACKS` to their comma-separated names, for example `FACTORIO_E2E_MODPACKS="bob's,vanilla"`. If the variable is unset, all discovered modpacks are tested. The test discovers the minimum Factorio version from each generated mod's metadata and fails with a clear message if the executable is too old.

Without `AP_FACTORIO_E2E=1`, the test is skipped, so it does not affect the normal fast test suite.