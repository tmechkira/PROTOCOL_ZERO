# Changelog

## 1.3.0 — 2026-11-24

- Split the old Skin category into Head (`Skin`) and `Body`, with a new Body slot, icon, and list in the demo.
- Added the Man/Demon part family filter (`include_man`, `include_demon`, `get_available_indices`, `set_part_families`). The demo shows the Man and Demon buttons when a Demon expansion is installed.
- Demon expansions are always merged after the base and other expansions, matching the source asset order.
- Hair now re-synchronizes the helmet hair when it is equipped or unequipped.

## 1.2.1 — 2026-11-11

- Rebuilt the character, animations, and demo from the latest Minimal Character Maker source.
- Updated all 20 animation clips, including the fishing clips, and the mount seating behavior.
- Added Arrow thumbnails to the base catalog.

## 1.2.0

- Refreshed artwork and demo from the latest Minimal Mount source.
- Added Gun, independent Fishing/Pickaxe storage, tool previews, and mining override.
- Updated hand conflict resolution, UI layout, animation labels, and expansion PPU metadata.


## 1.1.0 — 2026-11-06

- Updated source artwork and rig, preserving 200-PPU image resolution.
- Added Mount, Pick, and Fishing categories, four fishing animations, procedural fishing line, mount seating, and two-handed equipment rules.
- Expanded the demo to eleven slots and retained compatibility with Parts Pack Vol.1.
- Removed unresolved external-pack entries from the base catalog.
- Stored rotation keys as floating-point values to prevent integer interpolation rounding.

## 1.0.0 — 2026-10-06

- Cleaned up customer documentation and package metadata for the release.
- Corrected the inventory of included demo assets and bitmap fonts.
- Added packaging checks to prevent internal review notices from entering customer archives.

## 1.0.0-rc.5 — 2026-09-08

- Added the Art Maker button response to every active demo button: 1.025x hover scale, 0.94x pressed scale with a blue tint, and a 0.14-second release transition.
- Registered runtime-generated part-list buttons as well as serialized controls while preserving each button's original scale, modulation, click area, and selected state.
- Renamed `Save Scene` to `Save Character` because the action saves the configured character scene and its 512x512 preview rather than the complete demo scene.

## 1.0.0-rc.4 — 2026-09-08

- Isolated Skin, Hair, Eye, and Beard RGB with `self_modulate` so changing the skin color no longer tints child sprites in the character hierarchy.
- Preserved the existing `modulate:a` animation tracks so Unity SpriteRenderer alpha animation remains independent from creator color channels.
- Added runtime and full-demo regressions for changing Skin while keeping Hair, Eye, and Beard colors unchanged.

## 1.0.0-rc.3 — 2026-09-08

- Serialized the complete map, character instance, creator panels, color picker, part thumbnails, and animation controls into `demo/main.tscn` so the demo is visible and editable before running it in the Godot editor.
- Kept catalog-dependent list rebuilding and all creator interactions in the runtime script while binding them to the serialized nodes.
- Added source and distribution checks that reject a one-node runtime-only demo shell.

## 1.0.0-rc.2 — 2026-09-04

- Added the complete 1920x1080 character maker demo, including its UI, sample map, and bitmap-only fonts, inside the standalone product directory.
- Packaged the archive inside one product-named folder with `project.godot` and a shared launcher so the extracted folder can be imported and run directly in Godot.
- Kept existing-project installation available by copying only the nested `addons/` directory.

## 1.0.0-rc.1 — 2026-09-02

- First version that converts the Unity `2D Minimal-CharacterMaker` asset into native 2D resources for Godot 4.7.1.
- Converted the `Character.prefab` rig with 43 nodes and 36 Sprite2D nodes, 16 AnimationClips (60 fps, 370 tracks), and the `OnAttackHit` and `OnSkillHit` events.
- Added the `LayerLabMinimalCharacter` runtime, which reproduces the `PartsManager` behavior: equip, unequip, and hide for 18 part types, exclusive display within groups, automatic HelmetHair and Arrow synchronization, 4 color targets, randomization, 10 Unity presets, and saved configurations.
- Copied 849 part PNG files byte-identically (snake_case) together with the catalog and preset JSON files.
- Verified macOS and Windows exports at runtime (no GDExtension required).
- Standardized all buyer-facing documentation and runtime comments in English.
