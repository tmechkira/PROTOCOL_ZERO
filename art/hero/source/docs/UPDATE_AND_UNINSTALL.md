# Updating and Uninstalling

## Update

1. Check the current version in `VERSION` and `CHANGELOG.md`.
2. Overwrite `addons/layer_lab/minimal_character_maker/` with the directory from the new archive. `textures/`, `character/`, and `runtime/` are generated files, so do not edit them directly.
3. Saved scenes (`configuration`) keep working as long as the schema version stays at 1. `apply_configuration()` rejects higher versions.
4. After updating, run the example scene once to check the parts and animations.

## Uninstall

Delete the `addons/layer_lab/minimal_character_maker/` directory. Game scenes that instantiate this product's scene and the saved scenes under `res://layer_lab_generated/minimal_character_maker/` will no longer open, so clean them up first.

## Updating from 1.2 to 1.3

Back up your project and saved characters first. Replace the complete `minimal_character_maker` folder and let Godot reimport it. The configuration schema stays at version 1. Old saved characters and presets load unchanged: presets without a `Body` entry equip Body 0. Install the Demon Pack 1 expansion only on version 1.3.0 or later. Parts Pack Vol.1 1.1.0 keeps working.

## Updating from 1.0 to 1.1

Back up your project and saved characters first. Replace the complete `minimal_character_maker` folder and let Godot reimport it. The public configuration schema remains version 1. Old Parts Pack Vol.1 catalogs remain supported. Re-create saved character scenes from configurations if they override old rig node paths: the rig now has a `Rider/` parent and separate `Visual` children. Hand conflicts are now resolved by unequipping conflicting items, matching the updated source.
