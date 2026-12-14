# Rokto & Rust — complete project reference

Updated: **14 December 2026 (Asia/Dhaka)**. Game-jam deadline supplied by the creator: **19 December 2026**. Exact submission time, timezone, jam rules, and required platform have not been supplied. There are five calendar days between these dates; this is not a verified five full days of working time.

This is the starting document for future work on this project. Read sections 1–4 and 15–18 before making changes. Paths below are relative to the Godot project root unless explicitly described as workspace paths.

## 1. What this reference establishes

This document reconstructs the project from the current game scripts, scenes, resources, configuration, local assets, and available Git history. It describes the implementation that exists, the development recorded by commits, and recommended remaining work separately.

The available conversation does not contain earlier editing sessions. Git commits establish changes, but do not reliably establish who edited each file, which assistant performed them, which prompts were used, or which Codex skills were invoked. Those details must not be invented. Asset filenames and code comments are evidence of intent, not proof of authorship, ownership, or release readiness.

Audit coverage: all 21 organized game GDScript files (7,761 lines), both organized shaders, all 15 organized game scenes, all three TileSet resources, project/export configuration, root compatibility copies, and asset metadata/inventory. Third-party addon source, addon samples, archived packs, unrelated games, and video recordings are inventoried or identified as supporting material rather than treated as authored game logic. Videos and binary artwork were not exhaustively visually reviewed. No runtime playtest was performed during this documentation pass.

## 2. Find the right project

Workspace: `C:/Users/USER/Desktop/rokto rust/`.

| Workspace item | Meaning |
| --- | --- |
| `remote_check/` | Active Git checkout and Godot project examined here. Despite its folder name, its configured title is **Rokto & Rust**. |
| `remote_check/project.godot` | Import/open this file in Godot. |
| `nabab/final.ase` | Existing editable Aseprite source outside the Godot root. Header reports 76 frames, 364 × 364 canvas, 32-bit color. Its exact relationship to the current exported sheet needs checking before re-export. |
| `nabab.zip` | Separate source/archive package; not the runnable Godot project. |
| `backgorund assets/` | Loose environment art and packs, including castle/dungeon images, ZIPs, and author notes. Preserve the actual misspelled folder name when resolving paths. |
| `New folder/` | Loose images/reference artwork; no confirmed game integration from location alone. |
| `Knucklehead_recovered/` | Separate Godot bike game with its own player/maps/autoloads. It is not Rokto & Rust's gameplay architecture. |
| `gamjam+/` | Other game/reference material, including a Wonderflower build. |
| Workspace MP4s/MP3s, `.gbc`, and dated ZIP | Playtest/reference recordings, sound experiments, another game's ROM, and backup material. They are not automatically imported by this Godot project. |

There was no new sprite attachment available in the request being documented. Do not assume `nabab/final.ase` is the newly promised sprite, or replace current artwork without identifying the intended file.

## 3. Game identity, story, and current scope

**Rokto & Rust** is a single-player 2D pixel-art action platformer with sword combat, a mechanical arm, parry, teleport dash, double jump, and wall climbing. The code and history mention Castlevania/The Fallen Crown pacing and layout references, Dead Cells style traversal/lore/teleporters, and Ruin Valley/GothicVania visual material. These are development references; the configured game title remains Rokto & Rust.

The protagonist is **Nabab AKA N'**. Menu text also spells the name **Nobab**. The established premise in menu/world dialogue is that Nabab was betrayed and killed in his original era, reincarnated into Hell, and fights to return to his present timeline with a Void Blade and Mech Arm.

Two content routes coexist:

1. **Current default jam route:** standalone main menu → character selection/loading → `scenes/levels/level3.tscn`, now a gothic cathedral **Act 1**. Explore the crypt/nave, climb the belfry, collect a Royal Key, cross the ramparts, defeat the Rusted Colossus, descend into the colosseum, and defeat the Undead Executioner. The raven and vault inscriptions provide local Ravensfall/tower/death lore. Victory offers replay or return to menu.
2. **Earlier story route retained in files:** `world.tscn` → `level2.tscn`. The Grim Reaper explains the betrayal, Hell, and the Time Spire; The Wise One supplies an encounter; ALLMIND and two Subminds lead into the three-form Wizard of Time. A timeline-restored choice leads to the present/forest scene, Grue, DarkSaber, and continuation/ending sequences. Dialogue leaves the Betrayer unresolved.

The default cathedral does **not** automatically enter the earlier hell/forest campaign. There is no demonstrated complete narrative bridge between these routes. Do not describe the earlier bosses as part of the normal cathedral playthrough, or interpret the filename `level3` as proof it is the third stage reached by the player.

## 4. Godot configuration and launch flow

| Setting | Current value |
| --- | --- |
| Engine feature declaration | Godot **4.7**, GL Compatibility, `config_version=5` |
| Main scene | `res://scenes/ui/main_menu.tscn` |
| Base viewport | 1920 × 1080; `canvas_items` stretch with `expand` aspect |
| Rendering | `gl_compatibility` desktop/mobile; Windows device-driver setting also contains `d3d12` |
| Pixel presentation | Nearest texture filtering; 2D transforms and vertices snap to pixels |
| Autoloads | `SettingsManager` → `scripts/core/settings_manager.gd`; `SfxSynth` → `scripts/core/sfx_synth.gd` |
| Export preset | Windows Desktop; all resources; no export path selected |
| Gameplay persistence | Settings save to disk; cathedral progress remains in the scene instance |

The menu's exported `launch_target_scene` defaults to `res://scenes/levels/level3.tscn`. Standalone mode changes to that scene after a loading presentation; embedded mode can emit `play_game` for the earlier world scene. Loading progress is driven by a 1.8-second timer, not measured background resource-loading progress.

The menu renders a live instance of Level 3 in a `SubViewport`, hides/disables that instance's player and player camera, hides its HUD, stops its level music, and adds a panning camera. This is a real scene instance, not a prerecorded background. Be aware of runtime level setup and AI still running in that preview.

## 5. Folder organization and file responsibilities

```text
remote_check/
  project.godot                  Godot entry configuration
  export_presets.cfg             Windows export configuration
  PROJECT_REFERENCE.md           This single project memory document
  scenes/
    ui/main_menu.tscn
    player/character_body_2d.tscn
    levels/{world,level2,level3}.tscn
    bosses/                      ALLMIND, DarkSaber, three wizard forms
    enemies/                     Minion and Grue scenes
    npcs/                        Grim Reaper and The Wise One
    projectiles/                 Wizard projectile
  scripts/
    core/                        Settings and procedural audio
    player/                      Player state machine and outline shader
    levels/                      Level directors, cathedral enemies/platform/light shader
    ui/                          Menu, animated health HUD, typewriter dialogue
    bosses/ enemies/ npcs/ projectiles/
  assets/
    sprites/                     Player, enemies, UI, environments, source-pack groups
    tilesets/                    dungeon, fallen_crown, gothic_church
    audio/music/                 Four music files
    fonts/                       CinzelDecorative-Bold.ttf
  addons/                       Third-party tools/frameworks
  addons_samples/ demo/          Third-party examples, not the main game
  _archive/                     Ignored raw/old packs
  .godot/                       Ignored generated import/editor cache
  *.gd / *.tscn                 Root compatibility copies; see below
```

### Root compatibility copies are important

The organization refactor preserved older root paths. These files are generally **real copies, not forwarding stubs**. The root player scene and organized player scene have the same body at this audit, with the root scene lacking the organized scene's header UID. Both point to `scripts/player/character_body_2d.gd` and `assets/sprites/player/nabab_final_sheet.png`.

Crucially, **Level 3 directly references `res://character_body_2d.tscn`**, while the menu reads SpriteFrames from `res://scenes/player/character_body_2d.tscn`. Updating only one scene can therefore make gameplay and menu previews disagree. Check references before moving or removing compatibility files. Keep UIDs unique; earlier commits explicitly fixed duplicate scene UIDs.

At the audit, the root scripts differing from their organized same-name versions are `character_body_2d.gd`, `main_menu.gd`, `settings_manager.gd`, `wizardboss.gd`, `wizardbosslevel_1.gd`, and `wizardbosslevel_2.gd`. Root copies of `boss`, `darksaber`, `grimreaper`, `grue`, `level2`, `minion`, `thewiseone`, `wizard_projectile`, and `world` match their organized scripts. Follow each scene's actual script reference rather than assuming a root script is active.

## 6. Current cathedral scene tree and generation

```text
Level3 (Node2D, @tool level3.gd)
  SCENARIO (CanvasLayer)
    TwilightSky
  SETUP
    player (root compatibility player scene)
      Camera2D
  MANAGERS
    bg_music
  ENVIRONMENT
    BG_Tiles (TileMapLayer)
    PropsBack
    AnimatedLights
    FG_Tiles (TileMapLayer)
    AtmosphereDust
  PLACEHOLDERS
    Spikes_1 / CeilingSpikes / Spikes_Trench (names prefixed Placeholder_)
    Placeholder_MovingBlock (AnimatableBody2D)
    Placeholder_Key / SecretChest
    Placeholder_Gate1 / Placeholder_Gate2 (StaticBody2D)
    Placeholder_MiniBoss / Placeholder_Boss (Area2D)
    Nine Mob_* nodes
  LightingLayer
    DarknessShader (ColorRect)
  CANVASSES
    Canvas (CanvasLayer)
      HUDSYSTEMPROTOTYPE
        HEALTH (legacy health UI hidden by the new bar)
        BOSSHEALTH / BossLabel / BOSSHEALTH
      status
      ObjectiveLabel
```

`PLACEHOLDERS` is a retained node-group name; these objects now receive actual sprites and gameplay. Node paths are hard-coded in the level director. Renaming them requires updating the script.

`level3.gd` is `@tool`. Its `_ready()` builds tile geometry, castle props, animated lights, and decorated gameplay objects **before** the editor-hint return. At runtime it also sets up the camera, health HUD, dialogue/audio, lore/runes, and gameplay signals. Editing painted cells alone is unreliable because `_build_world_tiles()` clears and reconstructs both TileMapLayers.

The level uses a 16 × 16 grid and `gothic_church_tileset.tres`. Foreground tiles define solid architecture and one-way platforms. The row-10 floor art has an eight-pixel transparent top margin, so `FLOOR_VISUAL_OFFSET = 8.0` is part of floor/sprite alignment. Preserve the relation between visual surfaces, collision shapes, enemy origins, shrines, and checkpoint coordinates when changing the atlas.

Runtime camera zoom is **4.2 × 4.2**, bounds `(0,0)` to `(3840,1120)`, physics processing, no position smoothing. Background tiles sit behind props/player; warm sconces, cool windows, and readable foreground flagstones establish depth.

## 7. Cathedral map, objectives, and progression

The geometry is built as seven connected areas: Entrance Crypt, Twin-Tier Combat Nave, Belfry Shaft, Royal Vault/Sky Ramparts, lower Spike Gauntlet/East Ascent, East Keep Sanctum, and Grand Cathedral Colosseum. The broad map spans roughly 240 tiles horizontally. The lower and upper routes are separated by thick solid architecture rather than a single flat floor.

```mermaid
flowchart LR
  A[Crypt and Nave] --> B[Belfry climb]
  B --> C[Royal Vault: key]
  C --> D[Sky Bridges and Gate 1]
  A --> E[Lower Spike Gauntlet and East Ascent]
  D --> F[East Keep: Rusted Colossus]
  E --> F
  F --> G[Gate 2 opens]
  G --> H[Colosseum: Undead Executioner]
  H --> I[Victory: replay or menu]
```

The graph describes intended navigation; exact gate bypasses and route reachability require a playtest.

| Event | Implemented result |
| --- | --- |
| Start | Checkpoint `(96,936)`; objective says find the top-left key and use wall climbing. |
| First ascent | `x > 620`, `y < 740` moves checkpoint to `(720,808)` when the initial checkpoint is still active. |
| Royal Vault | `x < 620`, `y < 290` moves checkpoint to `(544,280)`. |
| Touch Royal Key | `has_key=true`; key animates/fades out; objective directs travel right. |
| Approach Gate 1 | Within 92 units, opens if `has_key`; otherwise shows locked message. |
| Touch Secret Chest | One-time heal of **one current health point**, capped at five, plus `bonus_attack_damage=10` (sword becomes 45). It does not increase maximum health despite the `+1 HEART` wording. |
| Reach East Keep | `x > 2320`, `y < 450` sets checkpoint `(2384,424)` and unlocks teleporters. |
| Enter miniboss zone | `x > 2480`, `y < 450` triggers Rusted Colossus dialogue and activation. |
| Defeat Rusted Colossus | Sets miniboss flag and opens Gate 2; objective directs descent to colosseum. |
| Enter final arena | `x > 3160`, `y > 760` triggers Executioner dialogue, music crossfade, activation, boss HUD. |
| Final boss at half HP | One-time speed increase: move 76 → 88, dash 265 → 275. This is a tuning change to the existing attack pattern. |
| Final boss dies | Victory dialogue, boss HUD/music fade, objective offers R replay / M menu. No automatic campaign transition. |
| Touch spikes | Shared 0.65-second hazard cooldown; calls player damage; if alive, returns to current checkpoint and clears velocity. Invulnerability/parry may prevent HP loss, but the relocation still occurs. |
| Player dies | Reloads the whole current scene after two seconds. Key, chest, boss, and checkpoint state reset. |

Four runes cycle sequentially with F after unlocking: **Nave `(640,928)` → Watchtower `(1904,240)` → Keep `(2384,416)` → Colosseum `(3136,928)` → Nave**. Destination Y adds the eight-pixel floor offset. These are not selectable fast-travel destinations.

Two examinable lore spots: raven at `(288,928)` and Royal Vault inscription at `(424,272)`. E opens dialogue near them. Prompt ranges are slightly wider than the actual activation ranges.

## 8. Player logic, controls, and combat contract

The player is a `CharacterBody2D` with `AnimatedSprite2D` and a capsule of radius 10, height 38, centered at `(0,-19)`. The sprite is positioned at `(0,-20)` so the body origin represents the feet. Runtime collision bitfield is layer **4** (Godot layer 3) and mask **1** (Godot layer 1). Legacy enemies use bitfield 2; projectiles query ground plus player with mask 5.

The controller joins `player`, emits `health_changed(current_hp,max_hp)` and `player_died`, and exposes `lock_controls()` / `unlock_controls()`. Level directors own encounter progression and death handling. Damage targets are discovered through `boss` and `enemies` groups and must support `take_damage`; optional `is_dead` and `hit_radius` properties affect checks.

States: `IDLE`, `WALK`, `SPRINT`, `JUMP`, `WALL_SLIDE`, `DODGE`, `ATTACK`, `MECH_ARM`, `PARRY`, `HURT`, `DEAD`. Normal movement selects SPRINT; WALK remains available in the state machine. This is a custom GDScript state machine, not a LimboAI behavior tree.

| Action | Controls | Behavior |
| --- | --- | --- |
| Move | A/D, Left/Right; existing UI actions | Accelerates toward 158 units/s; braking and air control are separate. |
| Jump | Space, W, `ui_up` | Ground jump, buffered/coyote jump, or one air jump. Early release reduces upward velocity. |
| Wall climb/jump | Hold into wall + jump | Requires `wall_jump_enabled` (enabled in Level 3); wall cling/slide and collision-tested upward teleport. Holding away gives an outward jump. |
| Detach/drop | S/Down; down + jump | Down releases wall; down+jump nudges below one-way platforms. |
| Sword | LMB / J | 35 damage, 46-unit effective horizontal reach plus target radius; 0.50-second action timer; animation frames 1–3 apply damage. |
| Parry | RMB / E | 0.68-second action/invulnerability window; incoming damage during PARRY triggers deflect feedback. No implemented reflected projectile/counterattack is established by this code. |
| Dash | Shift / M / C | Collision-tested 96-unit teleport, then brief movement at 110 units/s; 0.22-second dodge timer; afterimage and invulnerability. No separate dash cooldown. |
| Mech Arm | T / K | 55 AoE damage in radius 96 plus target radius; hit on frame 7; 1.15-second action timer and 1.5-second cooldown. |
| Examine lore | E nearby | Level director opens typewriter dialogue. Also assigned to player parry: check input ordering. |
| Use rune | F nearby | Cycles to next rune after Keep unlock. |
| Dialogue advance | Space / Enter / keypad Enter / E / Z / LMB | First input finishes the line; next advances. |
| Victory controls | R / M | Replay scene or menu. M also remains a player dash binding; check event ordering after victory. |

Movement tuning: gravity 1020; ground jump Y −430; air jump Y −385; ground acceleration 1600; friction 2400; air acceleration 1100; coyote time 0.10 s; jump buffer 0.12 s. Wall slide cap 20; reduced wall gravity 80; wall coyote 0.14 s; upward teleport 76 units. Exported `use_flat_ground_clamp` supports the earlier flat encounters; it defaults false. Do not enable it on the cathedral map because it clamps the player to local Y=0.

Sword hits check facing, horizontal/vertical reach, and a ground-mask line-of-sight ray; each target is damaged once per swing. Mech Arm currently uses radial proximity and **does not use the sword's wall-occlusion test**. Sword bonus affects sword damage only.

Health is a five-hit system. `take_damage(_amount,from_pos)` deliberately ignores the supplied amount and subtracts exactly **one** health point per accepted hit. Legacy bosses/projectiles still advertise larger damage numbers; those do not become equivalent health loss. Standard hurt invulnerability is 0.6 s. Dash sets a 0.30-second invulnerability timer but clears the flag when its 0.22-second state timer ends, so do not promise a full 0.30-second dodge protection window without verifying it. Death emits a signal; it does not itself decide where to respawn.

Feedback includes camera shake, sprite squash/stretch and flashes, cyan/gold shockwaves/deflect rings, dust/slam particles, teleport afterimages, a purple aura, and the subtle white outline shader.

## 9. Player art and animation layout

Current rendered sheet: `assets/sprites/player/nabab_final_sheet.png`. The scene slices it into **128 × 96** atlas cells, using twelve row indices (0–11). Earlier `8row_master` and `master_sheet_*` variants remain available but are not the player scene's current texture.

| Animation | Row | Frames | FPS | Loop |
| --- | --- | --- | --- | --- |
| walk | 0 | 4 | 8.5 | Yes |
| sprint | 0 | 4 | 10.5 | Yes |
| sword | 1 | 6 | 12 | No |
| idle | 2 | 4 | 7 | Yes |
| mech arm_1 | 3 | 15 | 13 | No |
| hurt | 4 | 3 | 9 | No |
| jump | 5 | 5 | 10 | No |
| dodge | 6 | 7 | 13 | No |
| wall_dash | 7 | 5 | 11 | No |
| wall_slide | 8 | 4 | 7 | Yes |
| dead | 9 | 5 | 8 | No |
| teleport | 10 | 6 | 10 | No |
| parry | 11 | 9 | 13 | No |

Frame timing drives damage, not just appearance. Preserve sword active frames 1–3 and Mech Arm frame 7 when replacing artwork, or deliberately revise the controller alongside the frame definitions. `teleport` exists as an animation resource; rune travel currently changes position directly and does not demonstrate use of that animation.

## 10. Cathedral enemies and bosses

All cathedral actors share `scripts/levels/level3_enemy.gd`, extending **Area2D**. They patrol by directly changing position; they are not grounded CharacterBody2D actors. They do not gain floor/wall physics from their visuals. Aggressive types check line of sight before a 0.45-second telegraph and dash; main-boss dash lasts 0.44 s, other dash lasts 0.32 s. Cooldowns are 1.65 s for main boss and 2.2 s otherwise after a dash. Contact uses `body_entered`, so sustained overlap behavior needs testing.

| Scene node / display name | Type | HP | Starting position |
| --- | --- | --- | --- |
| Mob_CryptSkeleton / Crypt Skeleton | gothic_skeleton | 65 | `(368,913)` |
| Mob_CryptHound / Hell Hound | hell_hound | 55 | `(512,915)` |
| Mob_NaveGhoul / Burning Ghoul | burning_ghoul | 75 | `(768,912)` |
| Mob_NaveDaisSkeleton / Nave Skeleton | gothic_skeleton | 70 | `(992,849)` |
| Mob_NaveWizard / Pyromancer | wizard | 85 | `(1152,781)` |
| Mob_BelfryGhost / Phantom Wisp | wisp | 55 | `(1456,480)` |
| Mob_RampartHound / Rampart Hound | hell_hound | 60 | `(736,243)` |
| Mob_WatchtowerWizard / Fallen Knight | hooded_knight | 90 | `(1856,229)` |
| Mob_GauntletGhoul / Gauntlet Ghoul | burning_ghoul | 80 | `(2240,912)` |
| Placeholder_MiniBoss / Rusted Colossus | mecha_golem | 160 | `(2720,396)` |
| Placeholder_Boss / Undead Executioner | undead_executioner | 320 | `(3584,906)` |

Some historical node names no longer match the chosen enemy type. The Pyromancer's type uses the shared patrol/telegraph/dash behavior; it does not automatically use the earlier wizard projectile AI. Wisp has animation/patrol support but is absent from the aggressive dash-type list. Only bat has the special vertical sine movement in this controller. Runtime visual setup overrides several exported hit radii, including mecha_golem → 26 and undead_executioner → 30; scene values alone are not the final runtime hitboxes.

Supported but not all instantiated types include skeleton_guard, boss_overlord, skeleton, bat, slime, ceiling_slime, ghost, flying_demon, and nightmare_boss. Sprite strips come from Ruin Valley/Gothic packs; current large bosses and hooded knight use Kronovi assets. Damage displays a popup/flash and health bar; death emits `defeated(enemy_node)` and shrinks/fades the actor. The final boss joins `boss`; other actors join `enemies`.

## 11. Earlier world and forest systems retained

`scripts/levels/world.gd` owns the original embedded menu, intro dialogue, cinematic bars/camera, hellfire/present/boss music blends, NPC conversations, ALLMIND encounter, wizard phase transitions, timeline-restored modal, and reborn/death modal. ALLMIND activates at a forward X threshold and wakes two minions; its defeat removes surviving minions. Wizard forms replace one another and hand their new instance back to the director via `phase_transition`.

| Script | Role and tuning |
| --- | --- |
| `bosses/boss.gd` | ALLMIND melee boss; 400 HP, speed 110, range 75; dormant/activate support, frame-based attacks, overhead health. |
| `enemies/minion.gd` | Submind melee enemy; 75 HP, speed 70, range 42; activated by the world encounter. |
| `bosses/wizardbosslevel_1.gd` | Sorcerer form; 220 HP, speed 85, arcane spread and teleport escape; creates phase 2. |
| `bosses/wizardbosslevel_2.gd` | Arcane Ascendant; 280 HP, speed 95, flame barrage/spread and teleport escape; creates phase 3. |
| `bosses/wizardboss.gd` | Final Archmage; 360 HP, speed 105, flame barrage, void nova, teleport ambush. |
| `projectiles/wizard_projectile.gd` | Direction/speed/type setup, bullet or fireball animation, four-second lifetime, body/proximity hit detection and impact fade; joins `enemy_projectiles`. |
| `npcs/grimreaper.gd` | Floating animated story character and drawn shadow; opening narrative is owned by world director. |
| `npcs/thewiseone.gd` | Proximity interaction, spoken/perished signals, floating animation and disappearance; joins `npcs`. |
| `enemies/grue.gd` | Despite its folder, an interactable story character with spoken/departed signals and departure sequence. |
| `bosses/darksaber.gd` | Forest/Time Beast encounter; 650 HP, walk speed 130, run 240, range 90, howl and melee; includes a scripted fatal void strike that directly calls player death. |
| `levels/level2.gd` | Forest parallax/lights, Grue conversation, DarkSaber encounter/cinematic endings, HUD, music, and return behavior. |

Earlier boss controllers clamp their own Y positions to fixed ground values. They are not general-purpose drop-in platform enemies for the cathedral. Their old numerical damage values also pass through the player's one-hit damage contract.

The earlier route contains both normal defeat and scripted cinematic/continuation logic. Its ending text includes the Betrayer still ruling in the present and the Time Spiral only beginning. Preserve this as existing narrative material; a unified final story and jam ending still need a deliberate decision.

## 12. Menus, HUD, dialogue, sound, and lighting

**Menu (`ui/main_menu.gd`):** constructs much of the UI in code. Main, character-selection, options, and loading views; sprite-based menu/options art; animated selection sword; Nabab idle and cycling move previews; flame/ember effects; live cathedral background. Other character tabs are coming-soon/unknown placeholders, not complete playable characters. Options expose fullscreen, sound toggle, and high/low graphics; underlying settings also support normal quality and four resolution choices.

**Settings (`core/settings_manager.gd`):** persists master volume, resolution index, fullscreen, and graphics quality to `user://settings.cfg`; defaults are 85 volume, 1920 × 1080, windowed false-fullscreen flag, high quality. Project startup window mode and autoload settings can differ because settings are applied on ready. Signals notify UI. Quality handling targets particles and named vignette/glow/forest-light nodes. Do not assume it scales every cathedral shader/effect. Repeated normal-quality application multiplies some current particle counts; verify repeated toggling if changing this code.

**Health HUD (`ui/nabab_hud_bar.gd`):** shared runtime `Control` attached under HUDSYSTEMPROTOTYPE; hides legacy HEALTH. Uses `ui_game_hud.png`, four frames at 7 FPS, cropped 37 × 17 regions from a strip with 64-pixel stride. A shader drains matching purple fill pixels based on HP; tweens health over 0.38 s and flashes/nudges on damage. This replaces the earlier visible five-heart layout while retaining five-hit gameplay.

**Typewriter dialogue (`ui/typewriter_dialogue.gd`):** CanvasLayer 5, runtime panel/speaker/RichTextLabel/prompt, 0.028-second character interval, punctuation delay and synthesized voice blips. Lines are dictionaries containing speaker/text and optional color/voice. The level locks player controls and toggles enemy `active` flags around dialogue, then resumes through `dialogue_finished`. That toggling does not preserve every enemy's earlier activation state; verify encounter ordering after lore conversations.

**Procedural audio (`core/sfx_synth.gd`):** creates mono 16-bit WAV buffers at 22,050 Hz, caches 18 named cues, and plays them through an eight-player round-robin pool. Cues cover menu, jump, cling, dodge, sword swing/hit, parry, mech arm, hurt, key/chest/gate, telegraph/defeat, and three voices. Voices are short synthesized blips, not recorded spoken dialogue. The procedural SFX do not establish rights to the separate music files.

**Music:** four MP3s are present: `Heroic Demise (New).mp3`, `Jesús Lastra - Cries From Hell.mp3`, `Jesús Lastra - Hydrosphere.mp3`, and `Nox Arcana.mp3`. Cathedral scene uses Hydrosphere; its final fight crossfades to Heroic Demise. Earlier scenes own their own music nodes/blending.

**Lighting (`levels/rv_lighting.gdshader`):** screen-texture canvas shader maps screen pixels into world coordinates and combines cool ambient tint with up to 16 nearest prioritized lights. Player lantern, warm sconces, cool windows, key/gates, bosses, runes, and lore markers supply light candidates. Light arrays are updated by `level3.gd` each runtime frame. The outline shader is installed by player setup. Do not detach the shader from its camera/world-coordinate updates when moving the level UI.

## 13. Assets, addons, and provenance

The non-import asset inventory contains **467 files**: 459 in sprites, four music files, three TileSets, and one font. This includes variants and license/source material, not 467 actively used resources. Detailed paths are in the appendices.

| Sprite folder | Files excluding `.import`/`.uid` | Purpose |
| --- | --- | --- |
| backgrounds | 6 | Parallax forest/background images and local license |
| bosses | 7 | Earlier boss sheets |
| castle_dungeon | 23 | Castle environment material |
| enemies | 3 | Earlier enemy sheets |
| fallen_crown | 5 | Earlier reference-derived environment resources |
| gothic_pack | 37 | Cathedral/environment and enemy sprites |
| kronovi | 24 | Executioner, golem, hooded knight and supporting art |
| npcs | 2 | Story-character artwork |
| player | 6 | Current Nabab sheet plus older variants |
| ruin_valley | 36 | Spikes, gates, chest/key, lights, enemies/environment |
| tilemap | 16 | Earlier environment/tile art |
| tiles | 64 | Additional individual tiles |
| ui | 230 | Menu, selection sword, health art, and Pixel Keys variants |

Installed addon files include **Aseprite Wizard 9.8.0**, **MetSys 1.6** (plus its editor extension), **Script-IDE 2.2.5**, and LimboAI binaries/demo content. Their presence does not prove they were used in earlier sessions. `project.godot` currently has no editor-plugin enable list and no MetSys game singleton/autoload. Current cathedral enemy logic is custom GDScript; no main-game behavior tree integration was established. Godot can still discover native extension files independently of editor-plugin enablement.

Local notices found: root `MIT License.txt` names Morbidember (Asset Store Content Creator); forest artwork's local notice names Luis Zuno/ansimuz and states CC0; Pixel Keys' local notice names JoshuaJennerDev and permits game use/modification but prohibits repackaging/redistribution/resale of the asset pack. Preserve those notices and review their original scope. The root notice is not proof that every imported sprite/music/font is covered. Confirm missing source-pack/music permissions and required credits before submission. This audit recorded local notices; it did not perform external license research.

## 14. Development history and skills

The Git checkout is on `main`. Audited HEAD: **`b30a11b` (8 December 2026)**. Available log records this progression:

| Date | Commit | Recorded development |
| --- | --- | --- |
| 12 Nov | c4809d2 | Initial complete project game files |
| 12 Nov | 4a7dda3 | MetroidvaniaSystem, extensions, sample project |
| 12 Nov | 5d4dbab | Script-IDE addon |
| 12 Nov | 72a93d2 | LimboAI addon/demo |
| 12 Nov | f0db3b7 | Refactor into scenes, scripts, assets |
| 13 Nov | c7084e7 | Nabab eight-row master sheet and platformer controller |
| 13 Nov | dd06477 | Sprite polish, five-heart HUD, jump/dash, overhead boss bars, scene organization |
| 13 Nov | 1765450 | File-reference/loading and player ground-collision fixes |
| 13 Nov | 05c9438 | Script UIDs for root compatibility |
| 27 Nov | 202ef7a | Castle Dungeon Level 3, Ruin Valley purple/black visuals, Nabab Aseprite animations |
| 27 Nov | f7afc24 | Merge of origin/main and Level 3/Nabab work |
| 27 Nov | e5de8dd | Duplicate root scene UID fixes |
| 27 Nov | 80fbbe3 | final.ase sprite update, animation smoothing, sprite menus, Level 3 background/zoom |
| 27 Nov | dec1fc6 | Animated HUD bar, player ground-shadow removal |
| 28 Nov | 76f0f21 | Standalone menu and loading into Level 3 |
| 2 Dec | e6f2f47 | SfxSynth, TypewriterDialogue, Act 1 features, input echo crash fix |
| 2 Dec | 406396b | Fallen Crown Act 1 layout work, teleport dash/wall jump, outline |
| 8 Dec | b30a11b | Cathedral visual overhaul, floor/enemy alignment, double jump, Kronovi bosses |

These commit subjects describe intended changes, not evidence that all behaviors passed playtesting. Use `git show <hash>` for the exact patch.

### Skills: what is actually known

**Verified for this documentation pass:** the Codex `codebase-onboarding` skill at `C:/Users/USER/.codex/skills/codebase-onboarding/SKILL.md`. Its bundled Python analyzer was inspected and run, then supplemented with Godot-specific script/scene/resource/reference and Git inspection. The generic analyzer does not recognize GDScript and includes `.godot` cache files, so its raw language/file totals are not used as authored-game counts here.

**Earlier development skill use:** unknown from the available evidence. No earlier skill-execution ledger or session transcript was supplied within the project. Aseprite Wizard, LimboAI, MetSys, and Script-IDE are Godot addons, not evidence of Codex skill invocation. Do not retroactively claim imagegen, design, coding, or other skills were used merely because their names are available now.

For future work, append the date, task, skill path/name if used, files changed, why, verification performed, and remaining issue to section 19. This will make the future history reliable.

## 15. Current working-tree state and concrete risks

Before this documentation was created, `git status --short` showed:

```text
 D addons/limboai/bin/~liblimboai.windows.editor.x86_64.dll
 M scripts/levels/level3.gd
?? assets/sprites/ui/pixel_keys/
```

The `level3.gd` change replaces plain interaction labels with a styled PanelContainer, E/F key icons, and small text. It loads black Pixel Keys icons, centers the prompt above lore/runes, and hides unavailable/locked icons. The Pixel Keys folder is untracked and must accompany the change if committed. The missing tilde-prefixed native DLL is pre-existing; do not restore/delete other binaries merely to tidy the tree. This documentation task did not modify those game files.

Prioritized observations to verify/fix, not claims of reproduced runtime failures:

1. **Story/naming drift:** Rusted Colossus/Executioner coexist with old strings such as Abyssal Demon, Skeleton Guard, Overlord, Pyramid Gate, and Dread Nightmare. Loading tips also lag the current enemies. Decide current display names and update all objective/status/dialogue/tip copies together.
2. **Root/organized copies:** gameplay and menu use different player scene paths; six root scripts differ. Audit inbound references before consolidating.
3. **Input overlap:** E is both parry and lore interaction; M is dash and post-victory menu. Test handled-event order in actual gameplay. The project Input Map alone does not document all bindings because the controller also reads physical keys directly.
4. **Dialogue activation state:** every `enemies` actor is paused then broadly reactivated except the miniboss; activation is not restored from a saved per-enemy state. Check lore after defeating bosses and before encounter starts. The miniboss initially inherits `active=true` before its introduction pauses it.
5. **Progress resets:** spike relocation uses checkpoints, but death reloads the whole scene. There is no implemented save/continue campaign or persistent cathedral checkpoint system.
6. **Physics limits:** Area2D enemies patrol/dash without world collision resolution; ensure placements cannot walk into walls/gaps. Mech Arm can hit across walls. Neither issue was reproduced during this static audit.
7. **HUD wording:** chest text says +1 heart, but only heals; five-hit health remains the real contract. Ensure descriptions match actual mechanics.
8. **Menu cost/loading:** menu builds a live full-level preview and uses timed loading. Test startup frame time, repeated menu returns, and audio overlap on a modest machine.
9. **Export readiness:** Windows preset has an empty output path, all-resource export, and no exclusions. Confirm actual artifact size, unused demo/addon inclusion, native extension compatibility, credits, and operation outside the editor.
10. **Jam requirements:** exact closing hour/timezone, allowed asset/AI use, required platform, and submission materials are not recorded here. Confirm them from the organizer before scheduling the final upload.

## 16. Five-day completion plan (recommendation, not completed work)

Keep the current cathedral slice as the default shipping scope unless the creator deliberately changes direction. The earlier campaign is useful preserved material, but combining two narrative routes now adds integration and testing work.

| Date | Focus | Concrete completion condition |
| --- | --- | --- |
| 14 Dec | Establish baseline; identify new sprite and submission requirements | This reference exists; current build opens; intended sprite and role are known; deadline hour/platform recorded. |
| 15 Dec | Integrate the supplied sprite; fix progression blockers | Correct scale/feet/hit frames in game and preview; full key → gate → miniboss → boss route reachable. |
| 16 Dec | Combat/readability and content consistency | Damage, parry, dash, hazards, HUD, enemy placement, dialogue, names and tips agree; deaths/victory recover correctly. |
| 17 Dec | Export and outside-editor testing | Windows build runs from its output folder; required assets/extensions included; known blockers resolved. |
| 18 Dec | Freeze features; polish submission | Credits, instructions, screenshots/gameplay capture and jam page materials ready; complete exported run tested. |
| 19 Dec | Final verification and submission buffer | Upload before the confirmed closing hour, download the submitted artifact, and smoke-test that exact build. |

The existing map, one playable character, one miniboss, one final boss, clear victory, controls, and stable exported build are the proposed minimum. Additional characters, a new campaign, behavior-tree migration, or structural cleanup should wait unless necessary to solve a shipping blocker.

## 17. Safe workflow for the next sprite and next edits

1. Read this document and inspect `git status --short`; preserve the existing uncommitted prompt work.
2. Identify the supplied sprite path and intended role. Inspect dimensions, transparency, frame layout/tags, source file, and rights. Do not infer that the old 364 × 364 Aseprite canvas exports directly to the current 128 × 96 atlas format.
3. Preserve editable source and export a clearly named transparent PNG under the correct `assets/sprites/` group. Use nearest filtering. Avoid overwriting an old sheet until the new layout is confirmed.
4. For player replacement, update both scene copies or consolidate deliberately after checking references; retain the feet origin and collision capsule. Update frame event timing if required.
5. If adding a cathedral enemy appearance, add its strip/grid definitions in `level3_enemy.gd`, then configure its scene node/type/HP/position. Adding a new type does not automatically provide a new AI pattern.
6. If changing the cathedral map, edit builder functions and matching placeholder/collision/checkpoint coordinates. Remember `@tool` regeneration and the floor's eight-pixel art offset.
7. Run targeted verification below, review the diff, then record actual results and skill use in this document. Do not commit unrelated user changes or delete preserved packs during a focused content task.

## 18. Run, export, and verify

Open `remote_check/project.godot` in a compatible Godot editor. F6 runs the selected scene; F5 runs the configured standalone menu. Select `scenes/levels/world.tscn` or `level2.tscn` explicitly to inspect the earlier route. A Godot executable was not found on PATH during this audit; no claim of successful parsing, running, or export is made.

Example PowerShell commands once `$godotExe` is set to the actual installed executable:

```powershell
$godotExe = 'C:\path\to\Godot.exe'
$projectRoot = 'C:\Users\USER\Desktop\rokto rust\remote_check'
& $godotExe --editor --path $projectRoot
# Headless import/parse smoke check; does not prove gameplay or rendering correctness:
& $godotExe --headless --path $projectRoot --editor --quit
# Run the configured game:
& $godotExe --path $projectRoot
# Export after compatible export templates and the output folder are available:
& $godotExe --headless --path $projectRoot --export-release 'Windows Desktop' 'C:\path\to\build\RoktoAndRust.exe'
```

Manual shipping verification:

- [ ] Menu opens, character preview uses the same art as gameplay, options persist, and the loading transition reaches cathedral.
- [ ] Move/jump/air jump/wall climb/drop-through are usable across the complete route; dash stops at solid geometry.
- [ ] Sword hits once per swing; Mech Arm fires on the intended frame; parry and invulnerability work; HP updates consistently.
- [ ] Royal Key opens Gate 1; chest heals and increases sword damage; miniboss opens Gate 2.
- [ ] Lore and rune prompts respond with their displayed keys; rune destinations are safe.
- [ ] Checkpoints/spikes/death behavior is understood and recoverable; no softlock after dialogue or hazard relocation.
- [ ] Both boss intros, half-health tuning, death/victory dialogue, replay and menu controls function.
- [ ] Audio transitions do not overlap unexpectedly; repeated menu/level changes remain stable.
- [ ] Exported build launches outside Godot, uses the intended entry scene, includes all required assets, and completes a full run.
- [ ] Credits/instructions and jam requirements are ready; submitted download matches the tested artifact.

Static verification performed for this document: literal quoted `res://` file references in the organized scripts/shaders/scenes, TileSets and project configuration resolved to existing local paths. Directory constants/dynamically constructed paths, UID resolution, GDScript parsing, native extensions, visuals and gameplay remain outside that check. The working-tree diff was inspected; root duplicate scripts and player scene bodies were compared.

## 19. Maintenance log and future-agent handoff

**2026-12-14 — documentation baseline:** Used `codebase-onboarding`; inspected local Godot implementation, assets/configuration, compatibility copies, and available Git log. Created this reference only. No gameplay/art integration or runtime verification completed. Pre-existing working changes preserved. New sprite attachment still to be identified.

For the next session: confirm sprite and closing hour/platform; open the existing project; establish a runtime/export baseline; prioritize blockers on the current cathedral route. Do not reconstruct the game from scratch or assume the earlier story route is connected to Act 1.

Future log entry format:

```text
Date and task:
Skill(s) actually used (name/path), or none:
Files changed and reason:
Verified behavior / checks run:
Remaining issue or next step:
```

The appendices below are generated from the same audited working tree. They are a lookup index, not proof that every listed asset is currently used or that every function was runtime tested.


## Appendix A. Complete organized game-script index

Each entry lists its source line count and declared functions as a navigation aid. Signals/constants and behavior are explained in the main sections.

### `scripts/bosses/boss.gd`

208 lines.

Functions: `_ready()`, `set_dormant()`, `activate_as_final_boss()`, `activate_boss()`, `_physics_process()`, `start_attack()`, `_on_frame_changed()`, `check_melee_hit()`, `take_damage()`, `die()`, `_on_animation_finished()`, `_draw()`.

### `scripts/bosses/darksaber.gd`

227 lines.

Functions: `_ready()`, `activate_boss()`, `play_howl()`, `_physics_process()`, `start_attack()`, `_on_frame_changed()`, `check_melee_hit()`, `take_damage()`, `die()`, `trigger_fatal_void_strike()`, `_on_animation_finished()`, `_draw()`.

### `scripts/bosses/wizardboss.gd`

208 lines.

Functions: `_ready()`, `activate_boss()`, `_physics_process()`, `start_cast()`, `fire_flameball_barrage()`, `fire_void_nova()`, `spawn_projectile()`, `perform_teleport_ambush()`, `_on_animation_finished()`, `take_damage()`, `die()`, `_draw()`.

### `scripts/bosses/wizardbosslevel_1.gd`

206 lines.

Functions: `_ready()`, `activate_boss()`, `_physics_process()`, `start_cast()`, `fire_arcane_spread()`, `spawn_projectile()`, `perform_teleport_escape()`, `_on_animation_finished()`, `take_damage()`, `transition_to_phase_2()`, `spawn_phase_2_boss()`, `_draw()`.

### `scripts/bosses/wizardbosslevel_2.gd`

224 lines.

Functions: `_ready()`, `activate_boss()`, `_physics_process()`, `start_cast()`, `fire_flame_barrage()`, `fire_arcane_spread()`, `spawn_projectile()`, `perform_teleport_escape()`, `_on_animation_finished()`, `take_damage()`, `transition_to_phase_3()`, `spawn_phase_3_boss()`, `_draw()`.

### `scripts/core/settings_manager.gd`

207 lines.

Functions: `_ready()`, `load_settings()`, `save_settings()`, `apply_all_settings()`, `set_volume()`, `increase_volume()`, `decrease_volume()`, `apply_volume()`, `set_resolution_index()`, `next_resolution()`, `prev_resolution()`, `toggle_fullscreen()`, `set_fullscreen()`, `get_current_resolution_text()`, `apply_resolution()`, `set_graphics_quality()`, `apply_graphics_quality()`.

### `scripts/core/sfx_synth.gd`

177 lines.

Functions: `_ready()`, `_process()`, `play()`, `play_voice()`, `_build_sfx_bank()`, `_pack_pcm()`, `_osc()`, `_make_sweep()`, `_make_arpeggio()`, `_make_noise()`, `_make_noise_sweep()`, `_make_impact()`, `_make_clang()`.

### `scripts/enemies/grue.gd`

150 lines.

Functions: `_ready()`, `_process()`, `_unhandled_input()`, `_on_interaction_body_entered()`, `_on_interaction_body_exited()`, `start_conversation()`, `depart()`, `_draw()`.

### `scripts/enemies/minion.gd`

154 lines.

Functions: `_ready()`, `set_dormant()`, `activate_enemy()`, `_physics_process()`, `start_attack()`, `_on_frame_changed()`, `check_melee_hit()`, `_on_animation_finished()`, `take_damage()`, `die()`, `_draw()`.

### `scripts/levels/level2.gd`

500 lines.

Functions: `_ready()`, `_process()`, `_input()`, `_on_dialogue_gui_input()`, `_on_grue_spoken()`, `trigger_darksaber_encounter()`, `_on_darksaber_defeated()`, `trigger_victory_ending()`, `_on_return_to_main_menu()`, `_on_player_died()`, `_on_darksaber_cinematic_end()`, `trigger_tale_will_continue()`, `show_npc_dialogue()`, `show_custom_dialogue_line()`, `advance_custom_dialogue()`, `finish_custom_dialogue()`, `_setup_heart_hud()`, `_update_heart_hud()`, `_on_player_health_changed()`, `_on_boss_health_changed()`, `show_temporary_banner()`, `blend_to_boss_music()`, `blend_to_level_music()`.

### `scripts/levels/level3.gd`

1270 lines.

Functions: `_ready()`, `_setup_dialogue_and_audio()`, `_crossfade_to_boss_music()`, `_play_sfx()`, `_run_boss_dialogue()`, `_setup_dead_cells_features()`, `_update_interact_prompt()`, `_process()`, `_update_lighting_shader()`, `_unhandled_input()`, `_check_zone_triggers()`, `_connect_gameplay()`, `_on_key_body_entered()`, `_on_chest_body_entered()`, `_on_spike_body_entered()`, `_on_mini_boss_defeated()`, `_on_main_boss_defeated()`, `_on_player_died()`, `_open_gate()`, `_flash_status()`, `_update_objective()`, `_decorate_gameplay_objects()`, `_set_repeating_spike_sprite()`, `_set_gate_sprite()`, `_make_strip_frames()`, `_build_world_tiles()`, `_build_castle_props()`, `_build_animated_lights()`, `_add_prop_grounded()`, `_add_vaulted_column()`, `_fill_solid_box()`, `_place_platform()`, `_place_bridge()`, `_fill_bg_solid()`, `_fill_bg_wainscot()`, `_fill_bg_pilaster()`, `_style_room_bg()`, `_place_gothic_window()`, `_place_candle_niche()`, `_place_cross_niche()`, `_place_balustrade_grounded()`, `_setup_hud_hearts()`, `_on_player_health_changed()`.

### `scripts/levels/level3_enemy.gd`

382 lines.

Functions: `_ready()`, `_setup_visuals()`, `_add_grid_anim()`, `_add_strip_anim()`, `_ensure_hp_bar()`, `_physics_process()`, `_has_line_of_sight()`, `_set_facing()`, `_restore_tint()`, `_start_telegraph_dash()`, `_on_body_entered()`, `take_damage()`, `_spawn_damage_popup()`, `_die()`.

### `scripts/levels/moving_platform.gd`

19 lines.

Functions: `_ready()`, `_physics_process()`.

### `scripts/levels/rv_lighting.gdshader`

49 lines.

Canvas shader; see rendering description above.

### `scripts/levels/world.gd`

999 lines.

Functions: `_ready()`, `_process()`, `_input()`, `_on_play_game_signal()`, `start_game_from_menu()`, `_on_dialogue_gui_input()`, `start_dialogue()`, `show_current_dialogue()`, `advance_dialogue()`, `finish_cutscene()`, `show_npc_dialogue()`, `show_custom_dialogue()`, `advance_custom_dialogue()`, `finish_custom_dialogue()`, `trigger_allmind_encounter()`, `_on_allmind_defeated()`, `trigger_wizard_encounter()`, `_on_wizard_phase1_transition()`, `_on_wizard_phase2_transition()`, `_on_wizard3_defeated()`, `_on_yes_button_pressed()`, `_on_no_button_pressed()`, `_on_player_died()`, `_on_reborn_yes_pressed()`, `_on_reborn_no_pressed()`, `blend_to_boss_music()`, `blend_to_level_music()`, `_setup_heart_hud()`, `_update_heart_hud()`, `_on_player_health_changed()`, `_on_boss_health_changed()`, `show_temporary_banner()`.

### `scripts/npcs/grimreaper.gd`

32 lines.

Functions: `_ready()`, `_process()`, `_draw()`.

### `scripts/npcs/thewiseone.gd`

155 lines.

Functions: `_ready()`, `_process()`, `_unhandled_input()`, `_on_interaction_body_entered()`, `_on_interaction_body_exited()`, `start_conversation()`, `perish()`, `_draw()`.

### `scripts/player/character_body_2d.gd`

946 lines.

Functions: `_ready()`, `_setup_particles()`, `_setup_purple_glow()`, `_physics_process()`, `_is_grounded()`, `_apply_gravity()`, `_clamp_ground()`, `_is_pressing_down()`, `_check_wall_stick()`, `_update_timers()`, `_get_horizontal_input()`, `_handle_ground_movement()`, `_handle_air_movement()`, `_handle_wall_slide_movement()`, `_unhandled_input()`, `can_act()`, `can_jump()`, `can_double_jump()`, `can_wall_jump()`, `can_attack()`, `jump()`, `double_jump()`, `_safe_teleport()`, `_spawn_afterimage()`, `wall_jump()`, `attack()`, `parry()`, `dodge()`, `use_mech_arm()`, `change_state()`, `_on_frame_changed()`, `_on_animation_finished()`, `_play_sfx()`, `_collect_damage_targets()`, `check_sword_hit()`, `execute_mech_arm_aoe()`, `_trigger_deflect_feedback()`, `take_damage()`, `die()`, `lock_controls()`, `unlock_controls()`, `play_anim()`, `trigger_camera_shake()`, `_update_camera_shake()`, `_update_sprite_wall_alignment()`, `_pulse_sprite_scale()`, `_flash_sprite()`, `_draw()`.

### `scripts/player/player_outline.gdshader`

24 lines.

Canvas shader; see rendering description above.

### `scripts/projectiles/wizard_projectile.gd`

85 lines.

Functions: `_ready()`, `setup()`, `_physics_process()`, `_on_body_entered()`, `impact()`, `dissipate()`.

### `scripts/ui/main_menu.gd`

1328 lines.

Functions: `_ready()`, `_process()`, `create_stylebox()`, `style_metroidvania_button()`, `build_metroidvania_ui()`, `build_level3_background()`, `build_flames_fx()`, `build_loading_screen_view()`, `start_loading_sequence()`, `finish_loading_sequence()`, `_unhandled_input()`, `build_main_view()`, `build_char_select_view()`, `create_move_card()`, `cycle_moveset_animation()`, `show_character_status()`, `build_options_view()`, `switch_view()`, `_on_settings_volume_changed()`, `_on_settings_res_changed()`, `_on_settings_graphics_changed()`, `_refresh_options_status()`, `update_options_ui()`, `update_graphics_buttons_ui()`, `get_nobab_sprite_frames()`.

### `scripts/ui/nabab_hud_bar.gd`

130 lines.

Functions: `attach_to_hud()`, `_build()`, `set_health()`.

### `scripts/ui/typewriter_dialogue.gd`

154 lines.

Functions: `_ready()`, `_build_ui()`, `start_dialogue()`, `_begin_line()`, `_process()`, `_input()`.

## Appendix B. Complete game-scene and compatibility index

| Scene | Referenced script(s) |
| --- | --- |
| `scenes/bosses/boss.tscn` | `res://scripts/bosses/boss.gd` |
| `scenes/bosses/darksaber.tscn` | `res://scripts/bosses/darksaber.gd` |
| `scenes/bosses/wizardboss.tscn` | `res://scripts/bosses/wizardboss.gd` |
| `scenes/bosses/wizardbosslevel_1.tscn` | `res://scripts/bosses/wizardbosslevel_1.gd` |
| `scenes/bosses/wizardbosslevel_2.tscn` | `res://scripts/bosses/wizardbosslevel_2.gd` |
| `scenes/enemies/grue.tscn` | `res://scripts/enemies/grue.gd` |
| `scenes/enemies/minion.tscn` | `res://scripts/enemies/minion.gd` |
| `scenes/levels/level2.tscn` | `res://scripts/levels/level2.gd` |
| `scenes/levels/level3.tscn` | `res://scripts/levels/level3.gd`, `res://scripts/levels/moving_platform.gd`, `res://scripts/levels/level3_enemy.gd` |
| `scenes/levels/world.tscn` | `res://scripts/levels/world.gd`, `res://scripts/ui/main_menu.gd` |
| `scenes/npcs/grimreaper.tscn` | `res://scripts/npcs/grimreaper.gd` |
| `scenes/npcs/thewiseone.tscn` | `res://scripts/npcs/thewiseone.gd` |
| `scenes/player/character_body_2d.tscn` | `res://scripts/player/character_body_2d.gd` |
| `scenes/projectiles/wizard_projectile.tscn` | `res://scripts/projectiles/wizard_projectile.gd` |
| `scenes/ui/main_menu.tscn` | `res://scripts/ui/main_menu.gd` |

Root compatibility scenes (inspect actual resource paths before editing):

- `boss.tscn`: `res://scripts/bosses/boss.gd`.
- `character_body_2d.tscn`: `res://scripts/player/character_body_2d.gd`.
- `darksaber.tscn`: `res://scripts/bosses/darksaber.gd`.
- `grimreaper.tscn`: `res://scripts/npcs/grimreaper.gd`.
- `grue.tscn`: `res://scripts/enemies/grue.gd`.
- `level2.tscn`: `res://scripts/levels/level2.gd`.
- `minion.tscn`: `res://scripts/enemies/minion.gd`.
- `thewiseone.tscn`: `res://scripts/npcs/thewiseone.gd`.
- `wizard_projectile.tscn`: `res://scripts/projectiles/wizard_projectile.gd`.
- `wizardboss.tscn`: `res://scripts/bosses/wizardboss.gd`.
- `wizardbosslevel_1.tscn`: `res://scripts/bosses/wizardbosslevel_1.gd`.
- `wizardbosslevel_2.tscn`: `res://scripts/bosses/wizardbosslevel_2.gd`.
- `world.tscn`: `res://scripts/levels/world.gd`, `res://scripts/ui/main_menu.gd`.

Root script counterparts (byte comparison at audit):

| Root script | Organized counterpart | Same content |
| --- | --- | --- |
| `boss.gd` | `scripts/bosses/boss.gd` | Yes |
| `character_body_2d.gd` | `scripts/player/character_body_2d.gd` | **No** |
| `darksaber.gd` | `scripts/bosses/darksaber.gd` | Yes |
| `grimreaper.gd` | `scripts/npcs/grimreaper.gd` | Yes |
| `grue.gd` | `scripts/enemies/grue.gd` | Yes |
| `level2.gd` | `scripts/levels/level2.gd` | Yes |
| `main_menu.gd` | `scripts/ui/main_menu.gd` | **No** |
| `minion.gd` | `scripts/enemies/minion.gd` | Yes |
| `settings_manager.gd` | `scripts/core/settings_manager.gd` | **No** |
| `thewiseone.gd` | `scripts/npcs/thewiseone.gd` | Yes |
| `wizard_projectile.gd` | `scripts/projectiles/wizard_projectile.gd` | Yes |
| `wizardboss.gd` | `scripts/bosses/wizardboss.gd` | **No** |
| `wizardbosslevel_1.gd` | `scripts/bosses/wizardbosslevel_1.gd` | **No** |
| `wizardbosslevel_2.gd` | `scripts/bosses/wizardbosslevel_2.gd` | **No** |
| `world.gd` | `scripts/levels/world.gd` | Yes |

## Appendix C. Complete non-generated asset inventory

All files below are under `assets/`; `.import` and `.uid` sidecars are excluded. Some are unused alternatives or source-pack material. Source images were not modified by this audit.

<details>
<summary>assets/audio — 4 files</summary>

```text
music/Heroic Demise (New).mp3
music/Jesús Lastra - Cries From Hell.mp3
music/Jesús Lastra - Hydrosphere.mp3
music/Nox Arcana.mp3
```

</details>

<details>
<summary>assets/fonts — 1 files</summary>

```text
CinzelDecorative-Bold.ttf
```

</details>

<details>
<summary>assets/tilesets — 3 files</summary>

```text
dungeon_tileset.tres
fallen_crown_tileset.tres
gothic_church_tileset.tres
```

</details>

<details>
<summary>assets/sprites/backgrounds — 6 files</summary>

```text
JWDLx5AZBtI.jpg
parallax_forest/license.txt
parallax_forest/parallax-forest-back-trees.png
parallax_forest/parallax-forest-front-trees.png
parallax_forest/parallax-forest-lights.png
parallax_forest/parallax-forest-middle-trees.png
```

</details>

<details>
<summary>assets/sprites/bosses — 7 files</summary>

```text
andromalius-57x88.png
darksaber_sheet.png
flameball-32x32.png
mage-1-85x94.png
mage-2-122x110.png
mage-3-87x110.png
mage-bullet-13x13.png
```

</details>

<details>
<summary>assets/sprites/castle_dungeon — 23 files</summary>

```text
anim_light1.png
anim_light2.png
anim_light3.png
anim_lights.png
background.png
dungeon_Assets.png
dungeon_Background_1.png
dungeon_Background_2.png
dungeon_Character_Sprite_Sheet.png
env_objects.png
env_objects_far.png
environment.png
ground.png
terrain.png
tiles/dungeon_stone.png
tiles/stone_brick.png
tiles/stone_top.png
tiles/wood_plank.png
walls.png
walls_far.png
walls_side_top.png
walls_side_top_far.png
wood_env.png
```

</details>

<details>
<summary>assets/sprites/enemies — 3 files</summary>

```text
Grue.png
GrueGrin.png
minion-45x66.png
```

</details>

<details>
<summary>assets/sprites/fallen_crown — 5 files</summary>

```text
fc_bridge_pano.png
fc_castle_approach.png
fc_sky_bridge.png
fc_sky_castle.png
fc_tileset.png
```

</details>

<details>
<summary>assets/sprites/gothic_pack — 37 files</summary>

```text
boss_nightmare_gallop.png
boss_nightmare_idle.png
burning_ghoul.png
cem_death.png
cem_ghost.png
cem_hellgato.png
cem_skeleton.png
cemetery_bg.png
cemetery_mountains.png
cemetery_tileset.png
church_bg.png
church_bg_clean.png
church_columns.png
church_tileset.png
enemy_death.png
fireball.png
flying_demon_attack.png
flying_demon_idle.png
ghost_attack.png
ghost_idle.png
hell_hound_idle.png
hell_hound_run.png
skeleton_rise.png
skeleton_walk.png
swamp_fire.png
swamp_ghost.png
ud_bone_shield.png
ud_death_speaker.png
ud_druid.png
ud_imp.png
ud_lever_down.png
ud_lever_up.png
ud_portal.png
ud_shadow_soul.png
ud_statue.png
ud_torch.png
wizard.png
```

</details>

<details>
<summary>assets/sprites/kronovi — 24 files</summary>

```text
hooded_knight/hooded_knight_attack.png
hooded_knight/hooded_knight_idle.png
mecha_golem/Mecha-stone Golem 0.1/ASE files/arm_projectile_glowing.ase
mecha_golem/Mecha-stone Golem 0.1/ASE files/Character.aseprite
mecha_golem/Mecha-stone Golem 0.1/ASE files/flatten_character.aseprite
mecha_golem/Mecha-stone Golem 0.1/ASE files/laser.ase
mecha_golem/Mecha-stone Golem 0.1/ASE files/layered_character.aseprite
mecha_golem/Mecha-stone Golem 0.1/PNG sheet/Character_sheet.png
mecha_golem/Mecha-stone Golem 0.1/weapon PNG/arm_projectile.png
mecha_golem/Mecha-stone Golem 0.1/weapon PNG/arm_projectile_glowing.png
mecha_golem/Mecha-stone Golem 0.1/weapon PNG/Laser_sheet.png
undead_executioner/Undead executioner puppet/allanimation.aseprite
undead_executioner/Undead executioner puppet/LayeredProject.aseprite
undead_executioner/Undead executioner puppet/main project.aseprite
undead_executioner/Undead executioner puppet/png/attacking.png
undead_executioner/Undead executioner puppet/png/death.png
undead_executioner/Undead executioner puppet/png/idle.png
undead_executioner/Undead executioner puppet/png/idle2.png
undead_executioner/Undead executioner puppet/png/skill1.png
undead_executioner/Undead executioner puppet/png/summon.png
undead_executioner/Undead executioner puppet/png/summonAppear.png
undead_executioner/Undead executioner puppet/png/summonDeath.png
undead_executioner/Undead executioner puppet/png/summonIdle.png
undead_executioner/Undead executioner puppet/summons1.aseprite
```

</details>

<details>
<summary>assets/sprites/npcs — 2 files</summary>

```text
black_death.png
disciple-45x51.png
```

</details>

<details>
<summary>assets/sprites/player — 6 files</summary>

```text
nabab_8row_master_gray808080.png
nabab_8row_master_transparent.png
nabab_final_sheet.png
nabab_master_sheet_med.png
nabab_master_sheet_pixel.png
pixel_spritesheet.png
```

</details>

<details>
<summary>assets/sprites/ruin_valley — 36 files</summary>

```text
sp_bat.png
sp_block.png
sp_boss_gate.png
sp_chain_parts.png
sp_chest.png
sp_darkness.png
sp_demonic_block.png
sp_dust_speck_part.png
sp_gate.png
sp_key.png
sp_key_pickup.png
sp_lever.png
sp_light_source.png
sp_one_way_door_back.png
sp_one_way_door_front.png
sp_palette_light.png
sp_player_landing_effect.png
sp_prison_cell_door.png
sp_sewer_gate.png
sp_skeleton.png
sp_skeleton_attack.png
sp_skeleton_guard.png
sp_skeleton_walking.png
sp_slime.png
sp_slime_ceiling.png
sp_small_chain_parts.png
sp_sparks_part.png
sp_spikes.png
sp_spikes_down.png
sp_spikes_left.png
sp_spikes_right.png
sp_torch.png
spike_down.png
spike_up.png
ts_dungeon_bg.png
ts_dungeon_fg.png
```

</details>

<details>
<summary>assets/sprites/tilemap — 16 files</summary>

```text
anim_light1.png
anim_light2.png
anim_light3.png
anim_lights.png
background.png
env_objects.png
env_objects_far.png
environment.png
ground.png
RPG_Fantasy_Starter_Pack.png
terrain.png
walls.png
walls_far.png
walls_side_top.png
walls_side_top_far.png
wood_env.png
```

</details>

<details>
<summary>assets/sprites/tiles — 64 files</summary>

```text
apple_red_01.png
arrow_01.png
axe_wood_splitting_01.png
backpack_LVL_01.png
backpack_LVL_02.png
backpack_LVL_03.png
beef_01.png
blackberry_01.png
blueberries_01.png
bomb_01.png
book_01.png
bow_loaded_01.png
bow_unloaded_01.png
cabbage_01.png
cabbage_pancake_01.png
carrot_01.png
cauldron_01.png
chest_closed_01.png
codfish_01.png
crystal_01.png
dagger_01.png
donburi_cod_01.png
egg_chicken_01.png
empty_potion_bottle.png
eyeball_01.png
feathers_01.png
flail_01.png
frying_pan_01.png
gold-coin_pile-L_01.png
gold-coin_pile-S_01.png
gold-coin_single_01.png
inkwell_01.png
kanabo_01.png
katana_01.png
labrys_01.png
lance_01.png
long_sword_01.png
mace_01.png
magic_dust_01.png
naginata_01.png
odachi_01.png
onion_yellow_01.png
pickaxe_01.png
pie_slice_blueberry_01.png
pike_weapon_01.png
potato_red_01.png
potion_blue_01.png
potion_green_01.png
potion_red_01.png
pouch_LVL_01.png
pouch_LVL_02.png
pouch_LVL_03.png
rice_panicles_01.png
roots_01.png
rope_01.png
short_sword_01.png
shovel_01.png
skuriken_01.png
snowberries_01.png
spider_eggs_01.png
stew_beef_01.png
tanto_01.png
tome_01.png
wheat_grains_01.png
```

</details>

<details>
<summary>assets/sprites/ui — 230 files</summary>

```text
heart_empty.png
heart_full.png
options_menu_sheet.png
pixel_keys/Pixel Keys - License.txt
pixel_keys/Tiles Black/pxkb_0.png
pixel_keys/Tiles Black/pxkb_1.png
pixel_keys/Tiles Black/pxkb_2.png
pixel_keys/Tiles Black/pxkb_3.png
pixel_keys/Tiles Black/pxkb_4.png
pixel_keys/Tiles Black/pxkb_5.png
pixel_keys/Tiles Black/pxkb_6.png
pixel_keys/Tiles Black/pxkb_7.png
pixel_keys/Tiles Black/pxkb_8.png
pixel_keys/Tiles Black/pxkb_9.png
pixel_keys/Tiles Black/pxkb_a.png
pixel_keys/Tiles Black/pxkb_alt.png
pixel_keys/Tiles Black/pxkb_ampersand.png
pixel_keys/Tiles Black/pxkb_angle_bracket_left.png
pixel_keys/Tiles Black/pxkb_angle_bracket_right.png
pixel_keys/Tiles Black/pxkb_arrow_down.png
pixel_keys/Tiles Black/pxkb_arrow_left.png
pixel_keys/Tiles Black/pxkb_arrow_right.png
pixel_keys/Tiles Black/pxkb_arrow_up.png
pixel_keys/Tiles Black/pxkb_asterisk.png
pixel_keys/Tiles Black/pxkb_at.png
pixel_keys/Tiles Black/pxkb_b.png
pixel_keys/Tiles Black/pxkb_backslash.png
pixel_keys/Tiles Black/pxkb_backspace.png
pixel_keys/Tiles Black/pxkb_bracket_left.png
pixel_keys/Tiles Black/pxkb_bracket_right.png
pixel_keys/Tiles Black/pxkb_c.png
pixel_keys/Tiles Black/pxkb_caps.png
pixel_keys/Tiles Black/pxkb_caret.png
pixel_keys/Tiles Black/pxkb_colon.png
pixel_keys/Tiles Black/pxkb_comma.png
pixel_keys/Tiles Black/pxkb_control.png
pixel_keys/Tiles Black/pxkb_curly_bracket_left.png
pixel_keys/Tiles Black/pxkb_curly_bracket_right.png
pixel_keys/Tiles Black/pxkb_d.png
pixel_keys/Tiles Black/pxkb_dash.png
pixel_keys/Tiles Black/pxkb_delete.png
pixel_keys/Tiles Black/pxkb_dot.png
pixel_keys/Tiles Black/pxkb_double_quote.png
pixel_keys/Tiles Black/pxkb_e.png
pixel_keys/Tiles Black/pxkb_end.png
pixel_keys/Tiles Black/pxkb_enter.png
pixel_keys/Tiles Black/pxkb_enter_icon.png
pixel_keys/Tiles Black/pxkb_equal.png
pixel_keys/Tiles Black/pxkb_escape.png
pixel_keys/Tiles Black/pxkb_exclamation.png
pixel_keys/Tiles Black/pxkb_f.png
pixel_keys/Tiles Black/pxkb_f1.png
pixel_keys/Tiles Black/pxkb_f10.png
pixel_keys/Tiles Black/pxkb_f11.png
pixel_keys/Tiles Black/pxkb_f12.png
pixel_keys/Tiles Black/pxkb_f2.png
pixel_keys/Tiles Black/pxkb_f3.png
pixel_keys/Tiles Black/pxkb_f4.png
pixel_keys/Tiles Black/pxkb_f5.png
pixel_keys/Tiles Black/pxkb_f6.png
pixel_keys/Tiles Black/pxkb_f7.png
pixel_keys/Tiles Black/pxkb_f8.png
pixel_keys/Tiles Black/pxkb_f9.png
pixel_keys/Tiles Black/pxkb_forwardslash.png
pixel_keys/Tiles Black/pxkb_function.png
pixel_keys/Tiles Black/pxkb_g.png
pixel_keys/Tiles Black/pxkb_grave_accent.png
pixel_keys/Tiles Black/pxkb_h.png
pixel_keys/Tiles Black/pxkb_hash.png
pixel_keys/Tiles Black/pxkb_home.png
pixel_keys/Tiles Black/pxkb_i.png
pixel_keys/Tiles Black/pxkb_insert.png
pixel_keys/Tiles Black/pxkb_j.png
pixel_keys/Tiles Black/pxkb_k.png
pixel_keys/Tiles Black/pxkb_l.png
pixel_keys/Tiles Black/pxkb_m.png
pixel_keys/Tiles Black/pxkb_money.png
pixel_keys/Tiles Black/pxkb_n.png
pixel_keys/Tiles Black/pxkb_num.png
pixel_keys/Tiles Black/pxkb_o.png
pixel_keys/Tiles Black/pxkb_p.png
pixel_keys/Tiles Black/pxkb_page_down.png
pixel_keys/Tiles Black/pxkb_page_up.png
pixel_keys/Tiles Black/pxkb_pause.png
pixel_keys/Tiles Black/pxkb_percent.png
pixel_keys/Tiles Black/pxkb_plus.png
pixel_keys/Tiles Black/pxkb_print.png
pixel_keys/Tiles Black/pxkb_q.png
pixel_keys/Tiles Black/pxkb_question_mark.png
pixel_keys/Tiles Black/pxkb_quote.png
pixel_keys/Tiles Black/pxkb_r.png
pixel_keys/Tiles Black/pxkb_s.png
pixel_keys/Tiles Black/pxkb_scroll.png
pixel_keys/Tiles Black/pxkb_semicolon.png
pixel_keys/Tiles Black/pxkb_shift.png
pixel_keys/Tiles Black/pxkb_shift_icon.png
pixel_keys/Tiles Black/pxkb_space_2.png
pixel_keys/Tiles Black/pxkb_space_4.png
pixel_keys/Tiles Black/pxkb_spacebar.png
pixel_keys/Tiles Black/pxkb_square_bracket_left.png
pixel_keys/Tiles Black/pxkb_square_bracket_right.png
pixel_keys/Tiles Black/pxkb_t.png
pixel_keys/Tiles Black/pxkb_tab.png
pixel_keys/Tiles Black/pxkb_tab_icon.png
pixel_keys/Tiles Black/pxkb_tab_icon_2.png
pixel_keys/Tiles Black/pxkb_tilde.png
pixel_keys/Tiles Black/pxkb_u.png
pixel_keys/Tiles Black/pxkb_underscore.png
pixel_keys/Tiles Black/pxkb_v.png
pixel_keys/Tiles Black/pxkb_vertical_bar.png
pixel_keys/Tiles Black/pxkb_w.png
pixel_keys/Tiles Black/pxkb_windows.png
pixel_keys/Tiles Black/pxkb_x.png
pixel_keys/Tiles Black/pxkb_y.png
pixel_keys/Tiles Black/pxkb_z.png
pixel_keys/Tiles White/pxkw_0.png
pixel_keys/Tiles White/pxkw_1.png
pixel_keys/Tiles White/pxkw_2.png
pixel_keys/Tiles White/pxkw_3.png
pixel_keys/Tiles White/pxkw_4.png
pixel_keys/Tiles White/pxkw_5.png
pixel_keys/Tiles White/pxkw_6.png
pixel_keys/Tiles White/pxkw_7.png
pixel_keys/Tiles White/pxkw_8.png
pixel_keys/Tiles White/pxkw_9.png
pixel_keys/Tiles White/pxkw_a.png
pixel_keys/Tiles White/pxkw_alt.png
pixel_keys/Tiles White/pxkw_ampersand.png
pixel_keys/Tiles White/pxkw_angle_bracket_left.png
pixel_keys/Tiles White/pxkw_angle_bracket_right.png
pixel_keys/Tiles White/pxkw_arrow_down.png
pixel_keys/Tiles White/pxkw_arrow_left.png
pixel_keys/Tiles White/pxkw_arrow_right.png
pixel_keys/Tiles White/pxkw_arrow_up.png
pixel_keys/Tiles White/pxkw_asterisk.png
pixel_keys/Tiles White/pxkw_at.png
pixel_keys/Tiles White/pxkw_b.png
pixel_keys/Tiles White/pxkw_backslash.png
pixel_keys/Tiles White/pxkw_backspace.png
pixel_keys/Tiles White/pxkw_bracket_left.png
pixel_keys/Tiles White/pxkw_bracket_right.png
pixel_keys/Tiles White/pxkw_c.png
pixel_keys/Tiles White/pxkw_caps.png
pixel_keys/Tiles White/pxkw_caret.png
pixel_keys/Tiles White/pxkw_colon.png
pixel_keys/Tiles White/pxkw_comma.png
pixel_keys/Tiles White/pxkw_control.png
pixel_keys/Tiles White/pxkw_curly_bracket_left.png
pixel_keys/Tiles White/pxkw_curly_bracket_right.png
pixel_keys/Tiles White/pxkw_d.png
pixel_keys/Tiles White/pxkw_dash.png
pixel_keys/Tiles White/pxkw_delete.png
pixel_keys/Tiles White/pxkw_dot.png
pixel_keys/Tiles White/pxkw_double_quote.png
pixel_keys/Tiles White/pxkw_e.png
pixel_keys/Tiles White/pxkw_end.png
pixel_keys/Tiles White/pxkw_enter.png
pixel_keys/Tiles White/pxkw_enter_icon.png
pixel_keys/Tiles White/pxkw_equal.png
pixel_keys/Tiles White/pxkw_escape.png
pixel_keys/Tiles White/pxkw_exclamation.png
pixel_keys/Tiles White/pxkw_f.png
pixel_keys/Tiles White/pxkw_f1.png
pixel_keys/Tiles White/pxkw_f10.png
pixel_keys/Tiles White/pxkw_f11.png
pixel_keys/Tiles White/pxkw_f12.png
pixel_keys/Tiles White/pxkw_f2.png
pixel_keys/Tiles White/pxkw_f3.png
pixel_keys/Tiles White/pxkw_f4.png
pixel_keys/Tiles White/pxkw_f5.png
pixel_keys/Tiles White/pxkw_f6.png
pixel_keys/Tiles White/pxkw_f7.png
pixel_keys/Tiles White/pxkw_f8.png
pixel_keys/Tiles White/pxkw_f9.png
pixel_keys/Tiles White/pxkw_forwardslash.png
pixel_keys/Tiles White/pxkw_function.png
pixel_keys/Tiles White/pxkw_g.png
pixel_keys/Tiles White/pxkw_grave_accent.png
pixel_keys/Tiles White/pxkw_h.png
pixel_keys/Tiles White/pxkw_hash.png
pixel_keys/Tiles White/pxkw_home.png
pixel_keys/Tiles White/pxkw_i.png
pixel_keys/Tiles White/pxkw_insert.png
pixel_keys/Tiles White/pxkw_j.png
pixel_keys/Tiles White/pxkw_k.png
pixel_keys/Tiles White/pxkw_l.png
pixel_keys/Tiles White/pxkw_m.png
pixel_keys/Tiles White/pxkw_money.png
pixel_keys/Tiles White/pxkw_n.png
pixel_keys/Tiles White/pxkw_num.png
pixel_keys/Tiles White/pxkw_o.png
pixel_keys/Tiles White/pxkw_p.png
pixel_keys/Tiles White/pxkw_page_down.png
pixel_keys/Tiles White/pxkw_page_up.png
pixel_keys/Tiles White/pxkw_pause.png
pixel_keys/Tiles White/pxkw_percent.png
pixel_keys/Tiles White/pxkw_plus.png
pixel_keys/Tiles White/pxkw_print.png
pixel_keys/Tiles White/pxkw_q.png
pixel_keys/Tiles White/pxkw_question_mark.png
pixel_keys/Tiles White/pxkw_quote.png
pixel_keys/Tiles White/pxkw_r.png
pixel_keys/Tiles White/pxkw_s.png
pixel_keys/Tiles White/pxkw_scroll.png
pixel_keys/Tiles White/pxkw_semicolon.png
pixel_keys/Tiles White/pxkw_shift.png
pixel_keys/Tiles White/pxkw_shift_icon.png
pixel_keys/Tiles White/pxkw_space_2.png
pixel_keys/Tiles White/pxkw_space_4.png
pixel_keys/Tiles White/pxkw_spacebar.png
pixel_keys/Tiles White/pxkw_square_bracket_left.png
pixel_keys/Tiles White/pxkw_square_bracket_right.png
pixel_keys/Tiles White/pxkw_t.png
pixel_keys/Tiles White/pxkw_tab.png
pixel_keys/Tiles White/pxkw_tab_icon.png
pixel_keys/Tiles White/pxkw_tab_icon_2.png
pixel_keys/Tiles White/pxkw_tilde.png
pixel_keys/Tiles White/pxkw_u.png
pixel_keys/Tiles White/pxkw_underscore.png
pixel_keys/Tiles White/pxkw_v.png
pixel_keys/Tiles White/pxkw_vertical_bar.png
pixel_keys/Tiles White/pxkw_w.png
pixel_keys/Tiles White/pxkw_windows.png
pixel_keys/Tiles White/pxkw_x.png
pixel_keys/Tiles White/pxkw_y.png
pixel_keys/Tiles White/pxkw_z.png
rokto_rust_logo_sheet.png
selection_menu_sheet.png
selection_sword.png
ui_game_hud.png
```

</details>

## Appendix D. Full current cathedral node-path index

Paths are relative to Level3. Runtime-created descendants (dialogue, prompt, HUD bar, props, sprites and lights) are additional to this serialized scene index.

```text
Level3 (Node2D)
SCENARIO (CanvasLayer)
SCENARIO/TwilightSky (TextureRect)
SETUP (Node2D)
SETUP/player (instanced scene)
SETUP/player/Camera2D (Camera2D)
MANAGERS (Node)
MANAGERS/bg_music (AudioStreamPlayer)
ENVIRONMENT (Node2D)
ENVIRONMENT/BG_Tiles (TileMapLayer)
ENVIRONMENT/PropsBack (Node2D)
ENVIRONMENT/AnimatedLights (Node2D)
ENVIRONMENT/FG_Tiles (TileMapLayer)
ENVIRONMENT/AtmosphereDust (CPUParticles2D)
PLACEHOLDERS (Node2D)
PLACEHOLDERS/Placeholder_Spikes_1 (Area2D)
PLACEHOLDERS/Placeholder_Spikes_1/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Placeholder_MovingBlock (AnimatableBody2D)
PLACEHOLDERS/Placeholder_MovingBlock/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Placeholder_MovingBlock/Sprite2D (Sprite2D)
PLACEHOLDERS/Placeholder_CeilingSpikes (Area2D)
PLACEHOLDERS/Placeholder_CeilingSpikes/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Placeholder_Key (Area2D)
PLACEHOLDERS/Placeholder_Key/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/SecretChest (Area2D)
PLACEHOLDERS/SecretChest/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Placeholder_Gate1 (StaticBody2D)
PLACEHOLDERS/Placeholder_Gate1/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Placeholder_Gate1/GateSprite (Sprite2D)
PLACEHOLDERS/Placeholder_MiniBoss (Area2D)
PLACEHOLDERS/Placeholder_MiniBoss/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Placeholder_MiniBoss/Label (Label)
PLACEHOLDERS/Placeholder_Spikes_Trench (Area2D)
PLACEHOLDERS/Placeholder_Spikes_Trench/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Placeholder_Gate2 (StaticBody2D)
PLACEHOLDERS/Placeholder_Gate2/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Placeholder_Gate2/GateSprite (Sprite2D)
PLACEHOLDERS/Placeholder_Boss (Area2D)
PLACEHOLDERS/Placeholder_Boss/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Placeholder_Boss/Label (Label)
PLACEHOLDERS/Mob_CryptSkeleton (Area2D)
PLACEHOLDERS/Mob_CryptSkeleton/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Mob_CryptHound (Area2D)
PLACEHOLDERS/Mob_CryptHound/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Mob_NaveGhoul (Area2D)
PLACEHOLDERS/Mob_NaveGhoul/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Mob_NaveDaisSkeleton (Area2D)
PLACEHOLDERS/Mob_NaveDaisSkeleton/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Mob_NaveWizard (Area2D)
PLACEHOLDERS/Mob_NaveWizard/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Mob_BelfryGhost (Area2D)
PLACEHOLDERS/Mob_BelfryGhost/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Mob_RampartHound (Area2D)
PLACEHOLDERS/Mob_RampartHound/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Mob_WatchtowerWizard (Area2D)
PLACEHOLDERS/Mob_WatchtowerWizard/CollisionShape2D (CollisionShape2D)
PLACEHOLDERS/Mob_GauntletGhoul (Area2D)
PLACEHOLDERS/Mob_GauntletGhoul/CollisionShape2D (CollisionShape2D)
LightingLayer (CanvasLayer)
LightingLayer/DarknessShader (ColorRect)
CANVASSES (Node)
CANVASSES/Canvas (CanvasLayer)
CANVASSES/Canvas/HUDSYSTEMPROTOTYPE (Control)
CANVASSES/Canvas/HUDSYSTEMPROTOTYPE/HEALTH (HBoxContainer)
CANVASSES/Canvas/HUDSYSTEMPROTOTYPE/HEALTH/TEXT (Label)
CANVASSES/Canvas/HUDSYSTEMPROTOTYPE/HEALTH/HEALTHBar (ProgressBar)
CANVASSES/Canvas/HUDSYSTEMPROTOTYPE/BOSSHEALTH (VBoxContainer)
CANVASSES/Canvas/HUDSYSTEMPROTOTYPE/BOSSHEALTH/BossLabel (Label)
CANVASSES/Canvas/HUDSYSTEMPROTOTYPE/BOSSHEALTH/BOSSHEALTH (ProgressBar)
CANVASSES/Canvas/status (Label)
CANVASSES/Canvas/ObjectiveLabel (Label)
```

## Appendix E. Recorded file-edit footprint

This lists current first-party script/scene/resource/configuration paths found in Git history, excluding asset binaries, generated UID/import files, archives, and third-party addons/examples. It records the latest commit touching each path; it does not attribute edits to a particular assistant. Renames/deletions and exact patches are available through Git.

| File | Latest recorded commit |
| --- | --- |
| `assets/tilesets/dungeon_tileset.tres` | e6f2f47 2026-12-02 feat: add SfxSynth audio, TypewriterDialogue, Dead Cells Act 1 upgrades, and fix input echo crash |
| `assets/tilesets/fallen_crown_tileset.tres` | 406396b 2026-12-02 Replicate Fallen Crown Act 1, add teleport dash/wall-jump & subtle player outline |
| `assets/tilesets/gothic_church_tileset.tres` | b30a11b 2026-12-08 feat: overhaul Act 1 cathedral visuals, exact floor/mob alignment, double-jump & Kronovi bosses |
| `boss.gd` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `boss.tscn` | e5de8dd 2026-11-27 fix: remove duplicate scene UIDs from root compatibility scenes |
| `character_body_2d.gd` | 80fbbe3 2026-11-27 feat: update Nabab sprites from final.ase, smooth animations, sprite main/options menus, and Level 3 background/zoom |
| `character_body_2d.tscn` | 80fbbe3 2026-11-27 feat: update Nabab sprites from final.ase, smooth animations, sprite main/options menus, and Level 3 background/zoom |
| `darksaber.gd` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `darksaber.tscn` | e5de8dd 2026-11-27 fix: remove duplicate scene UIDs from root compatibility scenes |
| `export_presets.cfg` | c4809d2 2026-11-12 Initial commit: Rokto & Rust complete project game files |
| `grimreaper.gd` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `grimreaper.tscn` | e5de8dd 2026-11-27 fix: remove duplicate scene UIDs from root compatibility scenes |
| `grue.gd` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `grue.tscn` | e5de8dd 2026-11-27 fix: remove duplicate scene UIDs from root compatibility scenes |
| `level2.gd` | dec1fc6 2026-11-27 feat: add animated ui_game HUD health bar and remove ground shadow reflection from Nabab |
| `level2.tscn` | e5de8dd 2026-11-27 fix: remove duplicate scene UIDs from root compatibility scenes |
| `main_menu.gd` | 80fbbe3 2026-11-27 feat: update Nabab sprites from final.ase, smooth animations, sprite main/options menus, and Level 3 background/zoom |
| `minion.gd` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `minion.tscn` | e5de8dd 2026-11-27 fix: remove duplicate scene UIDs from root compatibility scenes |
| `project.godot` | e6f2f47 2026-12-02 feat: add SfxSynth audio, TypewriterDialogue, Dead Cells Act 1 upgrades, and fix input echo crash |
| `scenes/bosses/boss.tscn` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scenes/bosses/darksaber.tscn` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scenes/bosses/wizardboss.tscn` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scenes/bosses/wizardbosslevel_1.tscn` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scenes/bosses/wizardbosslevel_2.tscn` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scenes/enemies/grue.tscn` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scenes/enemies/minion.tscn` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scenes/levels/level2.tscn` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `scenes/levels/level3.tscn` | b30a11b 2026-12-08 feat: overhaul Act 1 cathedral visuals, exact floor/mob alignment, double-jump & Kronovi bosses |
| `scenes/levels/world.tscn` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `scenes/npcs/grimreaper.tscn` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scenes/npcs/thewiseone.tscn` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scenes/player/character_body_2d.tscn` | 80fbbe3 2026-11-27 feat: update Nabab sprites from final.ase, smooth animations, sprite main/options menus, and Level 3 background/zoom |
| `scenes/projectiles/wizard_projectile.tscn` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scenes/ui/main_menu.tscn` | 76f0f21 2026-11-28 feat: boot to standalone MainMenu with loading screen into Level 3 |
| `scripts/bosses/boss.gd` | dd06477 2026-11-13 feat: polish Nabab sprites, add 5-heart HUD, jump/dash controls, overhead boss bars, and organize scene hierarchy |
| `scripts/bosses/darksaber.gd` | dd06477 2026-11-13 feat: polish Nabab sprites, add 5-heart HUD, jump/dash controls, overhead boss bars, and organize scene hierarchy |
| `scripts/bosses/wizardboss.gd` | dd06477 2026-11-13 feat: polish Nabab sprites, add 5-heart HUD, jump/dash controls, overhead boss bars, and organize scene hierarchy |
| `scripts/bosses/wizardbosslevel_1.gd` | dd06477 2026-11-13 feat: polish Nabab sprites, add 5-heart HUD, jump/dash controls, overhead boss bars, and organize scene hierarchy |
| `scripts/bosses/wizardbosslevel_2.gd` | dd06477 2026-11-13 feat: polish Nabab sprites, add 5-heart HUD, jump/dash controls, overhead boss bars, and organize scene hierarchy |
| `scripts/core/settings_manager.gd` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scripts/core/sfx_synth.gd` | e6f2f47 2026-12-02 feat: add SfxSynth audio, TypewriterDialogue, Dead Cells Act 1 upgrades, and fix input echo crash |
| `scripts/enemies/grue.gd` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scripts/enemies/minion.gd` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scripts/levels/level2.gd` | dec1fc6 2026-11-27 feat: add animated ui_game HUD health bar and remove ground shadow reflection from Nabab |
| `scripts/levels/level3.gd` | b30a11b 2026-12-08 feat: overhaul Act 1 cathedral visuals, exact floor/mob alignment, double-jump & Kronovi bosses |
| `scripts/levels/level3_enemy.gd` | b30a11b 2026-12-08 feat: overhaul Act 1 cathedral visuals, exact floor/mob alignment, double-jump & Kronovi bosses |
| `scripts/levels/moving_platform.gd` | 202ef7a 2026-11-27 feat: add Castle Dungeon level3, Ruin Valley purple-black theme, and Nabab Aseprite animations |
| `scripts/levels/rv_lighting.gdshader` | b30a11b 2026-12-08 feat: overhaul Act 1 cathedral visuals, exact floor/mob alignment, double-jump & Kronovi bosses |
| `scripts/levels/world.gd` | dec1fc6 2026-11-27 feat: add animated ui_game HUD health bar and remove ground shadow reflection from Nabab |
| `scripts/npcs/grimreaper.gd` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scripts/npcs/thewiseone.gd` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scripts/player/character_body_2d.gd` | b30a11b 2026-12-08 feat: overhaul Act 1 cathedral visuals, exact floor/mob alignment, double-jump & Kronovi bosses |
| `scripts/player/player_outline.gdshader` | b30a11b 2026-12-08 feat: overhaul Act 1 cathedral visuals, exact floor/mob alignment, double-jump & Kronovi bosses |
| `scripts/projectiles/wizard_projectile.gd` | f0db3b7 2026-11-12 refactor: organize project structure into scenes, scripts, and assets |
| `scripts/ui/main_menu.gd` | e6f2f47 2026-12-02 feat: add SfxSynth audio, TypewriterDialogue, Dead Cells Act 1 upgrades, and fix input echo crash |
| `scripts/ui/nabab_hud_bar.gd` | dec1fc6 2026-11-27 feat: add animated ui_game HUD health bar and remove ground shadow reflection from Nabab |
| `scripts/ui/typewriter_dialogue.gd` | e6f2f47 2026-12-02 feat: add SfxSynth audio, TypewriterDialogue, Dead Cells Act 1 upgrades, and fix input echo crash |
| `settings_manager.gd` | 80fbbe3 2026-11-27 feat: update Nabab sprites from final.ase, smooth animations, sprite main/options menus, and Level 3 background/zoom |
| `thewiseone.gd` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `thewiseone.tscn` | e5de8dd 2026-11-27 fix: remove duplicate scene UIDs from root compatibility scenes |
| `wizard_projectile.gd` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `wizard_projectile.tscn` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `wizardboss.gd` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `wizardboss.tscn` | e5de8dd 2026-11-27 fix: remove duplicate scene UIDs from root compatibility scenes |
| `wizardbosslevel_1.gd` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `wizardbosslevel_1.tscn` | e5de8dd 2026-11-27 fix: remove duplicate scene UIDs from root compatibility scenes |
| `wizardbosslevel_2.gd` | 1765450 2026-11-13 Fix file loading references and Nabab ground collision physics |
| `wizardbosslevel_2.tscn` | e5de8dd 2026-11-27 fix: remove duplicate scene UIDs from root compatibility scenes |
| `world.gd` | dec1fc6 2026-11-27 feat: add animated ui_game HUD health bar and remove ground shadow reflection from Nabab |
| `world.tscn` | e5de8dd 2026-11-27 fix: remove duplicate scene UIDs from root compatibility scenes |
