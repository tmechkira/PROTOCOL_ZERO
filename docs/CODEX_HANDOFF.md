# Codex handoff — Protocol Zero

Basic loot and upgrades tested. Area 01 confirmed. Warden difficulty acceptable. Visual redesign pending. Bus ladder awaits player testing.
Steps 18 and 19 remain unimplemented.
Use `git log` and actual code as the current source of truth.

## Vision and working agreement

Youssef is learning Godot. Reply in Moroccan Arabic, explain nodes and Inspector
settings simply, implement one requested part, run/test, commit locally, and wait.
See [AGENTS.md](../AGENTS.md) for persistent instructions.

Story: hostile AI machines oppress humanity. A young survivor gathers survivors,
builds colonies and seeks a shutdown code. Intended final hero: dark hood and a
glowing blue robotic arm. Current purchased character is a temporary small
cartoon figure with dark hair/clothing, not that final design.

## Implemented

- Acceleration/deceleration on ground and in air; variable-height jump, one air
  jump, 0.1 s coyote time and jump buffer, apex assistance, stronger falling
  gravity, maximum fall speed.
- Two normal dashes per landing, horizontal only, queued second dash,
  second-dash sprite afterimages and GPU burst.
- Super dash: hold E until fully charged, release; early release does nothing. A new gameplay action cancels charging even on the release tick. Press E again to restart. Movement held before E is allowed.
  Exported distance/speed/damage/cooldown; swept once-per-dash hit detection.
- Slide: short collider, deceleration, jump out when clear, prevents standing
  under a ceiling, slow crawl after slide ends in a tunnel.
- Super Down: damage/effect strength scales with actual slam height. Below
  `min_height`, no damage, shockwave, dust or shake. S remains the original shortcut;
  down + F in air also invokes it. Camera shake respects level bounds.
- One-second wall slide. A jump into a reachable lip rises along the wall.
  A wall kick sweeps the player shape along its predicted arc. A reachable opposite wall locks movement and facing toward it. Kicks into open air or above a pillar allow steering after the initial 0.15 s push. Wall contact faces the current wall, even with a gun aimed behind. Landing restores normal gun posing. No same-wall spam,
  alternating walls remain climbable. **Air jump is consumed at wall contact**.
- Falling ledge grab with RayCast2D and body/path clearance. Catch Walk Off
  catches a straight corner behind the player after the late jump window.
  Exclude traps with the trap group on the body or nearby Area2D.
  Use no_ledge_grab on a platform to disable grabbing. Up or AZERTY Z buffers a climb for 0.15 s. Space climbs while hanging,
  down drops, opposite + Space jumps away. Grab restores dashes, not air jumps.
- Automatic vault over short, narrow obstacles only when a collision-free path
  and supported landing exist. Every tick advances at the incoming horizontal
  speed. See [Part 4 tuning](TESTING.md#ledge-and-vault-tuning) for prior values.
- Level boundaries, camera limits/follow, fall-below-level respawn.
- AnimatedSprite2D hero. Existing rig motions baked to SpriteFrames; many parkour
  states reuse Jump/Run/Roll poses rather than dedicated animations.
- Health.depleted starts death. HumanHUD uses an animated fixed-width health rail,
  sword energy cells and medical capsules. The rail follows current/max health.
  V uses a stored capsule for up to 30 HP. Full health preserves the capsule.
  Walk over supplies to store up to three of each. Stocks survive respawn within the run.
  Each charged swing spends one cell on start, even on a miss. An empty sword
  still performs free normal attacks. E dash has its own independent cooldown.
- Sword: LMB release selects left/right/up or airborne down. Buffered hits keep their own direction. F strikes horizontally toward facing. Three ground hits (15/20/30), one air slash (18), combo buffer,
  active swing window, once per target per swing, wall occlusion, target knockback,
  white flash, floating numbers and local hit stop.
- Pistol: X cycles sword/pistol/rifle; continuous cursor aim; left mouse
  shoots/holds to repeat. 12 damage, 12-round magazine, 4 shots/s, 1.1 s reload on R.
  Swept ray bullets stop on walls/enemies; code-drawn muzzle flash, visual recoil,
  impact sparks; ammo display beside capsules. Unlimited reserve ammo for now.
  No shooting during super dash, slam, hanging, climb or vault. Running/jumping
  remain available. Switching weapons cancels a reload without refilling ammo.

- Rifle: 7 damage, 30 rounds, 10 shots/s, R reloads in 1.8 s. Shares the pistol
  bullet, aim, hold-to-fire, HUD and movement restrictions. Independent magazines
  and cooldowns. Switching cancels reload. Spread grows with fire and recovers on
  release. Tune Player/GunCombat → Rifle. See [rifle.md](rifle.md).

- Weapon wheel: hold Tab and move the mouse to equip instantly. Release only closes.
  Center keeps the last selection. Gold marks equipped, cyan marks hover. Movement continues.
  Opening cancels sword attacks and super charge, blocks new attacks, shots and X.
  Switching uses the same equip_weapon method as X. Tune radius and dead zone
  on HumanHUD/Root/WeaponWheel in scenes/human_hud.tscn.
  For future weapons append a contiguous Weapon enum entry in gun_combat.gd,
  map its name to an icon in scripts/weapon_wheel.gd and implement its behavior.
  The wheel derives sector angles and X order from the enum.

- GroundRobot in `scenes/enemy_test.tscn` patrols, detects with line of sight,
  chases, warns before a melee hit, takes damage and dies. Open
  `scenes/ground_robot.tscn` and select GroundRobot to tune its exports.
  Defaults: 100 HP, patrol 58 px/s, chase 138 px/s, detection 210 px,
  attack reach 68 px, 0.55 s warning, 10 damage and 1.25 s cooldown.
  Assign Player on the instance. Both actors use Health and take_damage.
  Sword and bullets use receive_knockback. Super Dash and Super Down call
  receive_special_push on supporting targets after their original filters.
  The body uses 128x128/servos_actuators_01.png from the archived sci-fi
  crafting salvage icons, with procedural tracks, eye and warning effects.

- Player death: Dead1 animation, movement and combat input locked. Tune Player →
  Respawn (delay 1.5 s, blinking protection 2 s). Spawn at the last touched
  `scenes/checkpoint.tscn` or level start. Place each marker at standing body
  center (28 px above ground). Checkpoints only persist within the current run.
  Fall below respawn_y skips the delay. Both paths restore full HP, movement
  charges, sword and full magazines. test_level.gd clears bullets and recreates
  respawn_enemy instances at their initial transforms with Inspector overrides.

- GroundRobot drops one bundle of metal and electronic components on depletion.
  Walk over it to collect. HumanHUD shows both totals. Use G near UpgradeStation
  to pause and open the fusion menu. Click a weapon and use G or Upgrade. Esc closes. Each weapon has three purchases starting at level zero.
  Player/WeaponUpgrades keeps costs, bonuses, levels and resources during this run.
  Respawn preserves purchases and refills the upgraded magazine. See [loot.md](loot.md).

- Area 01 (Ash Street) uses the existing player, camera, robot, checkpoint,
  upgrade station and level logic. The Windows launcher opens scenes/area_01.tscn.
  The 38,800 px route includes six patrol encounters with ten robots, checkpoints
  at x=8310 and 22430, one workbench at 8540 and the Terminus boss arena starting at 37300.
  See [area_01.md](area_01.md). F5 still opens the original movement test.

- Warden 01 shares health.gd and the four target groups covering all five attacks.
  Area01/TerminusBoss exports combat and reward tuning. The boss test inherits
  Area 01 with the player near the gate. Death resets an active encounter. Victory
  awards salvage once, reopens the arena and pauses until Esc.

- Run_Field_Test.bat opens scenes/field_test.tscn for a short integrated course.
  Five beacons, a reusable target, three salvage robots, fusion station and Warden.
  Health debug keys are enabled here. The default launcher still opens Area 01.

## Not implemented / next work

Wait for feedback on `scenes/field_test.tscn`. No inventory, crafting or disk saves.

Earlier requests were interrupted by later tasks:

- Fire sword: burn over time, dedicated color, exported tuning, variant key.
- Electric sword: brief stun and jump to one nearby enemy, dedicated color.
- Pilotable robot: interact to enter/exit, move/jump, camera handover, separate
  integrity, forced eject/disable at zero.
  Assign Player.controlled_mech on entry and clear on exit. The HUD automatically
  reads its Health and Battery children (health.gd). Tested with a stand-in.

Longer-term plans, not authorized to build automatically: colonies, farming,
crafting, looting, cave digging, additional enemies, pilotable robots and unlockable abilities.
The previous training ranges still use passive targets.

## Controls (current, avoid collisions)

| Action | Input |
|---|---|
| Move | Physical A/D (AZERTY Q/D) or arrows. Walk for 0.25 s, then accelerate to run. Reverse without restarting the delay. |
| Jump | Space |
| Dash | Shift, horizontal only |
| Super dash | Hold E, release after full charge |
| Slide | C while running |
| Crouch | Hold Down or S on floor, move to crawl |
| Super Down | S in air, or down/S + F in air |
| Ladder | Up to attach, Down/S to descend from edge, release to hold, Space jumps away. Blocks attacks and dash. |
| Ledge climb | Up or physical W (AZERTY Z), Space while hanging |
| Ledge drop | Down/C/S |
| Ledge jump away | Opposite direction + Space |
| Sword | Click toward a target (downward only in air), hold 0.8 s until gold and release for 60 base damage, F for quick slash. Down + click in air slams. |
| Sword / pistol / rifle | X cycles, or hold Tab and move to a sector |
| Aim guns | Continuous cursor aim. Legs follow movement, upper body aims. Hold RMB for precision walking |
| Shoot | Left mouse button |
| Reload | R |
| Fusion station | G opens, click weapon, G confirms, Esc closes |
| Health test | H damage 15, J heal 15, K full health |

Health test inputs are raw key handling in `test_level.gd`, not Input Map actions.
They can be disabled with `health_test_controls`.

## Architecture map

| File / scene | Responsibility |
|---|---|
| `scripts/player.gd` | CharacterBody2D movement/state machine; calls weapon switch/hit-stop/reset hooks |
| `scenes/player.tscn` | Standing 32×56 body, dynamic slide posture, wall/ledge/vault rays, visuals, health/HUD, sword/gun |
| `scripts/hero_visual.gd` | Reads movement states, plays SpriteFrames, flips sprite, pauses animation for sword hit stop |
| `scripts/ground_robot.gd` | Enemy states, ledge checks, warning, attack and death |
| `scripts/health.gd` | Independent health, `changed`, `depleted`, damage/heal/reset |
| `scripts/human_hud.gd`, `vitals_display.gd` | HUD binding and procedural vitals |
| `scripts/sword_combat.gd` | Combo timing, queries, target deduplication, sword drawing and local hit stop |
| `scripts/sword_target.gd` | Passive CharacterBody2D target; health, knockback, flash, numbers, auto reset at zero |
| `scripts/gun_pose.gd` | Independent animated legs, original chest and head parts in gun stance. Special traversal and sword use the full sprite. |
| `scripts/gun_combat.gd` | Equip state, aim, ammo/reload/fire cooldown, gun/muzzle drawing, ammo label |
| `scripts/pistol_bullet.gd`, `bullet_impact.gd` | Swept ray bullet and procedural impact particles |
| `scripts/super_dash_hitbox.gd` | Actual-travel swept hitbox; per-dash target deduplication |
| `scripts/test_dummy.gd` | Older Area2D diagnostic targets counting damage; separate from health-based sword targets |
| `scripts/test_level.gd` | Respawn, health-test keys, optional slam readout |
| `scripts/camera_shake.gd`, `slam_wave.gd` | Bounded shake and procedural expanding shockwave |
| `scenes/dust.tscn`, `dash_burst.tscn` | GPU particles and simple shader |

Damage uses `take_damage(amount)`. Health-based targets forward to their Health
child. Sword optionally calls `receive_knockback` and `start_hit_stop`; bullets
optionally call `receive_knockback`. Filters: `sword_vulnerable`, `gun_vulnerable`,
`super_dash_vulnerable`, `super_down_vulnerable`. World uses collision layer 1;
damage targets use layer 2. Do not merge group semantics accidentally.

Hit stop is local to player/sword and the struck target, not global time scaling.
Charged strikes use the same wall checks and one hit per target, with extended reach and push. Weapon upgrades also increase charged damage. The sword cancels for incompatible movement states or when either gun is equipped.
Gun recoil changes drawing only. GunCombat → Accuracy tunes stance spread, walk speed and RMB focus. Rifle bloom adds to stance spread.

## Assets and portability

- `NewItems/`: 27 original ZIP/RAR archives copied byte-for-byte, around 171 MB.
  `inventory.json` records SHA-256 checksums. Both separately named SFX RAR copies
  were deliberately retained. `.gdignore` prevents Godot import, not Git tracking.
- `art/hero/source`: purchased Layer Lab Minimal Character Maker extracted with
  `res://` resource paths relocated into this project. Original archive retained.
- Source animations: Idle, Walk, Attack, Skill, Run, Roll, Jump, Jump Attack, Dance,
  Victory, Defeat, Stun, Dead1/2/3, Double Attack, four Fishing animations.
- `art/hero/frames`: baked Idle/Run/Jump/Roll/Dead1, 128×128 frames, manifest.
  `hero_frames.tres` maps named gameplay states; `animation_mapping.json` documents
  reuse. `tools/bake_hero.gd` requires a graphical renderer, not headless.
- All runtime resources are local. No dependency on the original Desktop path or
  temporary files is required to play. `.godot/` is regenerated on import.

## Known limits / cautions

- Hero has no final hood/robot arm art. Sword is a procedural blade/slash over the
  existing sprite, not a newly baked dedicated attack animation.
- HumanHUD/Root/Vitals accepts set_indicator(kind, fraction, relevant) for shield,
  stamina, oxygen and temperature. set_status(id, texture) adds an effect, null clears it.
  The corresponding gameplay systems are pending.
- Training target labels may overlap floating numbers briefly; targets auto reset
  after zero health rather than being removed permanently.
- Burn and stun exports do not yet exist: don't claim those variants work.
- Earlier movement docs/tests may mention air-jump recharge at walls. That rule
  was superseded; `tests/wall_jump_no_air_check.gd` is the current regression.
- Historical tests in the first PC's `%TEMP%` are NOT portable or committed.
  Use the repository tests listed in `TESTING.md`; add focused tests when needed.

## Git state and transfer

Remote: `https://github.com/tmechkira/PROTOCOL_ZERO.git`, branch `main`.
Check `git status -sb` and compare HEAD to the remote when asked about transfer.
Local commits require an explicitly authorized push to reach another PC.
