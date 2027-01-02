# Running and checking Protocol Zero on another PC

## Setup

Work in the directory containing `project.godot` and `.git`. Install Godot 4
(last verified: 4.8 stable). The original machine's executable path is not portable.
Use Godot's console executable for logs, and the normal executable for the visible game.

PowerShell example — replace the executable path:

```powershell
$godotExe = 'C:\path\to\Godot_console.exe'
& $godotExe --headless --path . --editor --import --quit
& $godotExe --path . res://scenes/area_01.tscn
```

In the editor: F5 runs `scenes/test_level.tscn`; F6 runs the open scene.
Import first on a fresh clone so textures and script classes are available.
Do not commit the generated `.godot/` folder.

## Available playable scenes

| Scene | What to check |
|---|---|
| `scenes/test_level.tscn` | Tap Q/D on AZERTY to walk, hold past 0.25 s to run, reverse at speed, release to brake. X cycles weapons. Full movement course, tunnel, slam platforms, pillars, camera limits and respawn |
| `scenes/wall_jump_test.tscn` | Alternate walls with pistol and rifle aimed backward. Steer back when the third kick clears the opposite pillar. Test both outer faces for free steering after the push. Face the destination, then the contacted wall. No extra air jump after wall contact. |
| `scenes/ladder_test.tscn` | Hold Up, release midway, continue to roof, Down to descend, direction + Space to detach. |
| `scenes/ledge_test.tscn` | Hang/climb/drop/jump-away, blocked ceiling rejection |
| `scenes/vault_test.tscn` | 24/48 px obstacles auto-vault, 112 px wall blocked |
| `scenes/super_dash_test.tscn` | Early/full E release, vulnerable versus immune old targets |
| `scenes/sword_test.tscn` | Click front/up/back in a combo, F for quick slash. Jump above rightmost target and click below for air cut. Down key + click slams. Hold to gold to charge. |
| `scenes/pistol_test.tscn` | X, mouse aim/fire, R reload, arbitrary angles, walls, shooting while moving |
| `scenes/rifle_test.tscn` | Tab wheel or X twice, hold fire, spread recovery, R reload, magazine retention, X back to sword |
| `scenes/enemy_test.tscn` | Watch patrol turn at the gap, jump across, dodge the red warning, check health and knockback. Restart with F6 after the robot dies. |
| `scenes/death_test.tscn` | Cross the gap and touch the beacon. Lose all HP, check input lock, full health, blinking, enemy reset, then drop into the gap to test immediate return. |
| `scenes/loot_test.tscn` | Kill robot, collect parts on foot, press G at station, choose a weapon, click Upgrade, close with Esc. Check costs, level cap and retained upgrades after falling. |
| `scenes/boss_test.tscn` | Move right to seal the gate. Dodge the charge and four shots, leave the slam zone. Verify faster phase II, retry after death, reward and Esc. |
| `scenes/field_test.tscn` | Run_Field_Test.bat opens the combined course. Press H twice, collect green capsule and press V. Release three gold sword strikes, verify a fourth is normal, then walk over a cyan cell and retry. Test movement, H/J/K health, weapon damage, salvage, upgrades and Warden. |
| `scenes/area_01.tscn` | Reach Terminus, check both beacons, G station and escalating patrols. Health debug keys are disabled here. |

Run the short integrated course separately and require `FIELD TEST CHECK FAILURES: 0`.
It uses movement inputs, scripted weapon aim, the fusion menu and a death at the boss gate.
Run the boss check separately for phase two and victory.

```powershell
& $godotExe --headless --fixed-fps 60 --path . --script res://tests/field_test_check.gd --quit-after 6500
```

The full route uses a longer timeout. Run it separately from short checks.

```powershell
& $godotExe --headless --fixed-fps 60 --path . --script res://tests/area_01_check.gd --quit-after 14000
```

Run the boss check with a longer timeout. Omit `--headless` to save charge, burst,
slam and victory previews under `user://`. Require `BOSS CHECK FAILURES: 0`.

```powershell
& $godotExe --headless --fixed-fps 60 --path . --script res://tests/boss_check.gd --quit-after 3500
```

Require `AREA 01 CHECK FAILURES: 0` and all traversal checks. The input replay
runs past enemies without stopping to fight. The route ends with a sealed arena and a death returning to checkpoint two. It measures traversal, not first-play duration.

All scenes use the same player resource. Vitals and ammo are in a CanvasLayer at
top left. H/J/K health testing is enabled in the test scenes and disabled in Area 01.

## Ledge and vault tuning

Open `scenes/player.tscn` and select Player → Ledge or Vault. F1 shows
settings, the remaining climb buffer, and speed and time for the last vault.

| Setting | Before Part 4 | Part 4 |
|---|---:|---:|
| Catch Walk Off | On | On |
| Ledge Reach | 6 px | 10 px |
| Ledge Hang Offset | 20 px | 20 px |
| Ledge Climb Speed | 180 px/s | 320 px/s |
| Ledge Regrab Delay | 0.35 s | 0.35 s |
| Ledge Climb Buffer | None | 0.15 s |
| Max Vault Height | 56 px | 56 px |
| Vault Max Width | 96 px | 96 px |
| Vault Min Run Speed | 120 px/s | 120 px/s |
| Vault Duration | 0.30 s fixed | 0.30 s minimum |
| Vault Ramp Time | None | 0.08 s per side |

In Ledge Test, tap Z (AZERTY) or Up a little before reaching an edge.
While hanging, press Space to climb, S/Down/C to drop, or Space with Q or D
away from the edge to jump off. S in free flight still triggers Super Down.
Check the low roof on the right. A grab consumes air jumps until landing.

In Vault Test, hold D across the short obstacles and return with Q.
Speed stays constant while the vertical path eases up and down. At 280 px/s,
a 40 px obstacle plus the 32 px body and two ramps takes about 0.43 s.
The path and landing must be clear. A new obstruction stops motion safely.

## Committed automated tests

Run relevant tests for the changed feature, not necessarily all tests for a small
documentation/UI change. For movement/combat integration changes, use the broader set:

```powershell
$checks = @(
    'super_dash_check',
    'wall_jump_no_air_check',
    'ladder_check',
    'ledge_check',
    'vault_check',
    'hero_visual_check',
    'human_hud_check',
    'sword_check',
    'aim_check',
    'pistol_check',
    'rifle_check',
    'weapon_wheel_check',
    'enemy_check',
    'death_check',
    'loot_check'
)
foreach ($check in $checks) {
    & $godotExe --headless --path . --script "res://tests/$check.gd" --quit-after 1600
    if ($LASTEXITCODE -ne 0) { throw "Check failed: $check" }
}
```

Inspect the output as well as exit codes. Some older assertion-style tests can
stop their coroutine without exiting Godot, then reach `--quit-after`; a zero exit
code alone is not proof of success. Require the expected PASS messages and no
`SCRIPT ERROR`, `Assertion failed`, or nonzero failure count.

| Test | Expected evidence |
|---|---|
| `super_dash_check.gd` | `SUPER DASH CHECK FAILURES: 0` including full-charge interruptions and simultaneous jump/release |
| `wall_jump_no_air_check.gd` | Two locked crossings, free reversal above the pillar and outside both walls; same-wall spam blocked; extra air jump blocked; landing restores normal double jump, reachable top, one second wall slide, crouch and horizontal dash |
| `ladder_check.gd` | `LADDER CHECK FAILURES: 0` |
| `ledge_check.gd` | `LEDGE CHECK FAILURES: 0` |
| `vault_check.gd` | `VAULT CHECK FAILURES: 0` |
| `hero_visual_check.gd` | `HERO VISUAL CHECK FAILURES: 0` |
| `human_hud_check.gd` | `HUMAN HUD CHECK FAILURES: 0` |
| `sword_check.gd` | `SWORD CHECK FAILURES: 0`, directional combo 15/20/30, air down hit 18, no duplicate hits |
| `aim_check.gd` | `AIM CHECK FAILURES: 0` |
| `pistol_check.gd` | `PISTOL CHECK FAILURES: 0` |
| `rifle_check.gd` | `RIFLE CHECK FAILURES: 0` |
| `weapon_wheel_check.gd` | `WEAPON WHEEL CHECK FAILURES: 0` |
| `enemy_check.gd` | `ENEMY CHECK FAILURES: 0` |
| `death_check.gd` | `DEATH CHECK FAILURES: 0` |
| `loot_check.gd` | `LOOT CHECK FAILURES: 0` |

Graphical verification (omit `--headless`) is required for visual effects:

```powershell
& $godotExe --path . --script res://tests/human_hud_check.gd --quit-after 1100
& $godotExe --path . --script res://tests/pistol_check.gd --quit-after 1000
& $godotExe --path . --script res://tests/rifle_check.gd --quit-after 1000
& $godotExe --path . --script res://tests/weapon_wheel_check.gd --quit-after 600
& $godotExe --path . --script res://tests/enemy_check.gd --quit-after 1600
& $godotExe --path . --script res://tests/death_check.gd --quit-after 1600
& $godotExe --path . --script res://tests/loot_check.gd --quit-after 1600
```

In Field Test, aim against travel, walk with RMB and fire with LMB. Compare reticle size at rest, running, crouched and airborne. R reloads without healing. K resets test HP.

In the rifle range hold Tab, point up for sword, lower right for pistol or lower left for rifle. Check that the equipped marker and HUD change immediately across sectors during one hold. Center keeps the last choice. Release closes the wheel. Verify X still cycles after closing.

The human HUD and hero visual tests can save preview images under `user://`.
On Windows this is normally `%APPDATA%\Godot\app_userdata\Protocol Zero\`.
Tests exercise mechanics but do not replace the user's feel/playability check.

Historical jump/dash/slide/slam scripts created under the first machine's `%TEMP%`
are not included in Git. Do not assume they exist on the new PC. The manual
movement course remains useful for those mechanics.

## Before committing / handing back

1. Inspect `git diff` and run `git diff --check`.
2. Run appropriate tests; inspect the logs and visually check changed effects.
3. Restart only this project's gameplay process; don't close unrelated games or editors.
4. Launch the relevant scene for the user.
5. Commit only intended files and report the commit hash, controls and how to test.
6. Stop for the user's test before the next feature.

For Markdown-only changes, verify links and file paths instead of rerunning the
entire gameplay suite. A quick project launch is enough to honor the user's
automatic-run preference.

## Verify transfer to GitHub

```powershell
git status --short
git rev-parse HEAD
git ls-remote origin refs/heads/main
```

Matching hashes mean remote `main` has the same committed tree. A clean worktree
means there are no tracked/untracked local changes shown by `git status`. Use
GitHub Desktop **Push origin** to transfer new commits, then **Fetch/Pull** on the
other PC. Never say a local commit was uploaded without checking.
