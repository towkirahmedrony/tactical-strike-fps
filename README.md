# Tactical Strike — Training Facility FPS (V1)

A native Android 3D first-person shooter built with **Godot 4.8-stable**, GDScript, and the **Mobile renderer**.
Single-player, offline. Mission: eliminate all 6 hostile soldiers in an abandoned military training facility and survive.

## Controls

| Action | Android touch | Desktop (for testing) |
|---|---|---|
| Move | Left virtual joystick | WASD / arrows |
| Look | Drag right side of screen | Mouse (captured) |
| Fire | FIRE button (hold) | Left mouse button |
| Aim (ADS) | AIM toggle button | Right mouse button (hold) |
| Reload | RLD button | R |
| Jump | JUMP button | Space |
| Sprint | Push joystick to the edge | Shift |
| Pause | II button (top right) | Esc / P |

## Gameplay flow

Main Menu -> Deploy -> Gameplay HUD -> Pause (resume / restart / graphics / quit) -> Victory (all hostiles eliminated) or Game Over (HP reaches 0) -> Play Again / Main Menu.

## Graphics presets

Low / Medium (default) / High, switchable in the main menu and pause menu, saved to `user://settings.cfg`.
Presets change 3D render scale (0.7 / 0.85 / 1.0), MSAA (off / 2x / 4x), directional shadow atlas size, and glow (High only).

## Project structure

```text
scenes/                 main.tscn (menu), game.tscn, player.tscn, enemy.tscn
scripts/autoload/       settings.gd, game_manager.gd (state, input actions), audio_manager.gd (SoundBank)
scripts/player/         player.gd (FPS controller, health, look)
scripts/weapons/        assault_rifle.gd (viewmodel, scheduled hitscan fire, recoil, reload)
scripts/enemies/        enemy.gd (FSM AI), soldier_visual.gd (articulated soldier + coded clips)
scripts/world/          level_builder.gd (compound, lighting, spawns, cover points)
scripts/ui/             hud.gd, virtual_joystick.gd, game_overlays.gd, main_menu.gd
scripts/fx/             impact_fx.gd (pooled impact shards + tracers)
scripts/game.gd         spawns player/enemies, wires signals
assets/textures/        procedural PNGs (ground, concrete, crate, metal, sandbag)
assets/audio/           synthesized WAV SFX (shot, reload, hit, hurt, footstep, UI)
tools/gen_assets.py     regenerates textures + audio (python3 + Pillow)
tools/qa_test.gd        headless gameplay smoke test (12 checks)
tools/preview_soldier.* QA scene: one patrolling soldier in front of a camera
.github/workflows/      Android debug APK build (GitHub Actions)
```

Collision layers: 1 = world, 2 = player, 3 = enemy. Player bullets scan layers 1+3; enemy line-of-sight scans 1+2.

## Enemy AI

FSM: IDLE -> PATROL -> ALERT -> COMBAT -> DEAD. Perception runs on a staggered 0.15 s timer
(distance, view cone, then a line-of-sight ray to the chest). Reaction delay 0.45 s before
the first burst, deliberate misses on the first shots of each burst, then burst/pause fire
with range and movement based hit chance. Damaged enemies seek the nearest cover point
(sandbag lines, crates, barriers). Stuck detection advances patrols so nobody freezes.

## Weapon

Assault rifle, hitscan raycast from the camera, 600 rpm scheduled on a shot clock
(frame-rate independent), 30-round magazine, 120 reserve, 1.5 s reload,
growing spread while firing/moving, recoil pitch offset that decays,
muzzle flash quad + light, impact dust/blood shards, tracers, hitmarker + tick sound.
Damage: 34 per body hit (3 hits to kill a 100 HP soldier), 30% falloff beyond 40 m.

## Run / test locally (desktop, no APK)

Requirements: Godot 4.8-stable editor binary and, only if you regenerate assets, Python 3 with Pillow.

```bash
# regenerate textures/audio (optional, files are already generated)
python3 tools/gen_assets.py

# import + headless gameplay QA (12 checks: spawn, fire, reload, damage,
# enemy detection, elimination, victory state) - exits non-zero on failure
godot --headless --path . --import
godot --headless --path . --script res://tools/qa_test.gd

# play in the editor binary (desktop controls listed above)
godot --path .

# soldier close-up capture (software renderer, writes PNG frames)
xvfb-run -a godot --path . --rendering-driver opengl3 --write-movie shots/p.png --quit-after 200 res://tools/preview_soldier.tscn
```

## Build the Android APK (GitHub Actions - no local SDK needed)

The APK is built in CI, not on a dev phone/PC. Steps:

1. Push this folder to a GitHub repository (repo root = this folder, `project.godot` stays at the root).
2. Open the repo **Actions** tab and run **Android Debug APK** (or push to `main`).
3. The workflow installs JDK 17 + Android SDK 35 + Godot 4.8 templates, runs the headless QA test,
   generates a debug keystore, exports a debug-signed APK, and uploads it as the
   `tactical-strike-debug-apk` artifact. Download it from the run page and sideload it.

Notes:
- Debug APK = debug-signed, installable on any Android device for testing. For Play Store release,
  create a release keystore, set `keystore/release*` in `export_presets.cfg` (or CI secrets), export release,
  and re-check the SDK versions for the current Play target requirement.
- `gradle_build/use_gradle_build=false`: the prebuilt Godot template APK is packed and signed directly,
  no Gradle/AGP download. Turn it on only for custom native code or plugins.
- Headless export does not create folders: the workflow makes `build/apk/` before exporting.

### Release APK (signed, GitHub Release)

Push a version tag to build the signed release APK and publish a GitHub Release with it attached:

```bash
git tag v1.0.0 && git push origin v1.0.0
```

The release workflow (`.github/workflows/android-release.yml`) decodes the release keystore from the
`RELEASE_KEYSTORE_B64` repository secret (with `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS` and
`RELEASE_KEY_PASSWORD`), exports with `--export-release`, and attaches
`tactical-strike-<version>-release.apk` to the GitHub Release. Never commit the keystore or its passwords.
Keep a backup of the keystore outside GitHub: every future update must be signed with the same key.

## Performance choices (mid-range Android target: 30 FPS floor, 60 FPS goal)

- Mobile renderer, ETC2/ASTC texture compression, shared materials, baked-look daytime lighting with one shadow-casting sun.
- Pooled impact shards and tracers (zero allocation while firing), no per-shot node creation.
- Enemy perception staggered at ~7 Hz per soldier, simple FSM, no navmesh/pathfinding cost at runtime.
- Graphics presets trade render scale/MSAA/shadows/glow; Medium is the default.

## Characters and assets

- Soldiers use a realistic rigged human model: `assets/characters/Soldier.glb` (the Mixamo Vanguard soldier from the three.js examples, MIT repository; see `ATTRIBUTION.md`). It has a helmet/visor, armor and camo, a full human skeleton with fingers, and embedded Idle/Walk/Run animation clips (11,376 triangles - light enough for 6 enemies on a mid-range phone).
- A rifle is attached to the right-hand bone at runtime in `scripts/enemies/soldier_visual.gd`, with a muzzle flash + light. Hit reactions are a short flinch and death is a fall at the fall pivot, since the model ships no hit/death clips. To swap in another rigged human, replace the GLB and map its clip names in `_resolve_clips()`; the enemy AI API (`set_locomotion / play_shoot / play_hit / play_death`) stays the same.
- Textures are generated by `tools/gen_assets.py` (Pillow noise/planks/scratches) and audio is synthesized in the same script (filtered noise bursts + tones). No other external assets, no license risk.


## Known V1 limitations

- No separate headshot hitbox (single capsule hitbox; damage is uniform per hit).
- Cover seeking moves to the nearest cover marker; there is no crouch cycle and no flank pathfinding.
- No grenades, multiple weapons, or multiplayer (by design for V1 scope).
- On-device frame pacing was not measured on real hardware; verify FPS on your phone after installing the CI APK.
