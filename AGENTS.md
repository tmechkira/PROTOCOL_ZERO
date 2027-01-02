# Protocol Zero — instructions for Codex

## Read first

Read `docs/CODEX_HANDOFF.md` for the current implementation and pending work,
then `docs/TESTING.md` for portable verification commands. Inspect the current
code and Git status before editing. This file describes this repository, not
other projects. The user's latest instructions override older project notes.

## Working with Youssef

- Reply in Arabic, preferably clear Moroccan Darija. The user is a beginner.
- Implement one requested feature/part at a time. Explain how to test it, then
  stop and wait for their feedback or `next`. Do not implement the whole backlog.
- Read and reuse existing code, damage interfaces, art and UI before adding systems.
- Preserve working movement, collision sizes and other features outside scope.
- Keep gameplay tuning exposed through `@export` variables.
- Explain which scene/node to open and what to change in Inspector. Provide
  complete updated scripts or links to the complete repository files, not just snippets.
- Automatically run Godot and appropriate tests after changes, and launch the
  relevant playable scene for the user. If execution is unavailable, say so.
- Save completed, verified work in a local Git commit visible in GitHub Desktop.
  Do not include unrelated user changes. A commit is not a push: report this clearly.
- Do not assume authorization to push, publish or change repository visibility.
  Check the user's current instructions. Comparing the local and remote branch is fine.
- Do not delegate to subagents unless explicitly requested.

## Technical constraints

- Godot 4, GDScript, 2D side view, Compatibility renderer. Last tested with Godot 4.8 stable.
- `project.godot` marks the project root. Do not hard-code the original PC's paths.
- The original checkout was nested inside another folder with an accidental `.git`.
  Use the Git root containing this `project.godot`; do not edit the outer repository.
- Keep `NewItems/` tracked: the user explicitly wants all purchased archives
  available when cloning onto another PC. Its `.gdignore` is for Godot, not Git.
- Do not commit `.godot/` caches. Preserve `.uid` and image import settings.
- Write scene/resource files as UTF-8 without BOM. Windows PowerShell
  `Set-Content -Encoding utf8` can add a BOM; use safe file writing instead.
- New combat effects use Godot drawing/UI/particles/shaders, no external art.
- Existing health: `scripts/health.gd`; damage receivers expose `take_damage(amount)`.
  Keep the sword, gun, super dash and slam target-group filters distinct.

## Rules that supersede earlier requests

- Human HUD uses compact mechanical health and sword cell rails at top left. V uses a medical capsule.
- Wall contact, wall jumps and ledge grabs consume the air jump. They must not
  restore double jump. Normal air jumps return on landing; alternating wall jumps
  remain possible. Wall jumps and ledge grabs still restore dash charges.
- Slam below `min_height` causes **zero damage and zero impact effects**.
- Gun aiming is continuous toward the cursor. X cycles sword/pistol/rifle,
  left mouse fires, hold right mouse for precise aim and walking, R reloads. Sword uses LMB release for slash, hold to gold then release for charged strike.
  Mouse sets the slash direction on release (left/right/up, down in air only). F remains a quick horizontal slash. Down + LMB with sword or down + F in air triggers Super Down.
  K resets health in test scenes.

## Current stopping point

Pistol and rifle accepted. Hold Tab and move to equip instantly. Release to close.
Step 20, Step 21 and basic loot/upgrades tested by the user. G opens the station.
Select with mouse, G or Upgrade buys, Esc closes. Area 01 confirmed.
Horizontal dash only. C slides, Down/S crouches on ground. One-second wall slide.
Wall jumps lock travel only toward a reachable opposite wall. Open kicks allow steering after the initial push. Hold toward a reachable top to jump over it.
GunPose legs follow movement. Head and torso follow aim except during parkour. Face the destination wall during wall jumps and the contacted wall on arrival. Physical A/D is Q/D on AZERTY.
Terminus contains Warden 01. Difficulty accepted. Appearance needs future revision.
Bus ladder added. Await feedback on scenes/ladder_test.tscn.
Resources, upgrades and checkpoints last for the current run.
Fire/electric swords and mech piloting remain pending. Mech HUD binding is tested with a stand-in.
Do not interpret old plans or the user's phrase "keep robot HUD" as proof that
robot code exists. Confirm actual repository contents.
