# Architecture — Turn-Based Timed-Hit RPG (`Slop_December_2026`)

## 1. Reference & Core Combat Identity
- **Inspiration:** *The Legend of Dragoon* — Dart's **Additions** (`Legend_of_Dragoon_All_Dart's_Additions.mp4`).
- **Combat Style:** **Hybrid Turn-Based + Timed-Hit Action (QTE Combo)** RPG.
  - Strategic turns decide *who* acts and *which* move/Addition is used.
  - Active execution uses real-time **converging square reticle** timing prompts during the attacker's combo animation.
- **Core Loop (Target Design):**
  1. Encounter starts → Camera frames party vs. enemies in arena positions.
  2. Turn queue picks the next combatant (speed/turn-order based).
  3. Player selects an action (`Attack / Addition`, later `Guard`, `Item`, `Skill/Special`).
  4. On `Attack`, attacker lunges in; camera shifts to a close-up over-the-shoulder angle.
  5. For each hit in the chosen Addition, a shrinking blue square converges onto a fixed center square; pressing the Confirm input inside the timing window chains the next hit, boosts damage multiplier, and grants bonus **SP**. Missing drops the remaining combo hits.
  6. Total damage & SP finalize → camera returns to the wide battle view.
  7. Enemy turn executes telegraphed attack (future milestone: timed-block/guard window).
  8. Repeat until all enemies fall (**Victory** → victory camera/pose, XP/gold/Addition mastery rewards) or party falls (**Defeat** → reset/respawn).

---

## 2. Rojo Folder Mapping (`default.project.json`)
- `src/shared/` → `ReplicatedStorage.Shared`
- `src/server/` → `ServerScriptService.Server`
- `src/client/` → `StarterPlayer.StarterPlayerScripts.Client`
- Runtime remotes folder (created by server on boot): `ReplicatedStorage.Remotes`
- Runtime input folder (created/synced for client): `ReplicatedStorage.Inputs` (`CombatContext` / `CombatConfirm` / `KeyboardBinding` = `Space`; mobile `TouchBinding` planned for M2)

---

## 3. Minimal Modular File Layout

### `src/shared/` (Pure Data & Helpers — no server secrets)
| Path | Responsibility |
|---|---|
| `src/shared/CombatTypes.luau` | Shared Luau `--!strict` types for BattleState, UnitSnapshot, AdditionDef, HitTiming, Remote payloads |
| `src/shared/CombatConfig.luau` | Global tuning constants: timing windows (Perfect/Good/Miss seconds), base camera offsets, turn delay, SP cap, max hits |
| `src/shared/Additions.luau` | Move/Addition definitions (id, displayName, hits[], windupSec, windowSec, damageMult, spGain, unlockLevel) — starts with 1–2 Dart-style test combos |
| `src/shared/UnitTemplates.luau` | Base player & enemy stat templates (maxHP, maxMP, maxSP, atk, def, speed, rigId, rewards) — starts with `Player` + `TrainingDummy` |
| `src/shared/Remotes.luau` | Exact string names & getter helpers for `ReplicatedStorage.Remotes` |

### `src/server/` (Server-Authoritative State & Validation)
| Path | Responsibility |
|---|---|
| `src/server/init.server.luau` | Bootstraps Remotes folder, initializes `CombatService` and `DataService`, connects player readiness (`Player.Presence`) |
| `src/server/CombatService.luau` | Owns active battle sessions, turn queue, server timestamps for QTE windows, anti-spam validation, win/loss detection, cleanup |
| `src/server/DamageCalculator.luau` | Authoritative damage, defense mitigation, combo multiplier, and SP gain calculation |
| `src/server/DataService.luau` | *(Milestone 6)* `DataStoreService` persistence wrapped in `pcall`, keyed `User_{UserId}` with `{player.UserId}` metadata (RTBF-ready) |

### `src/client/` (Presentation, Input, Camera & Juice)
| Path | Responsibility |
|---|---|
| `src/client/init.client.luau` | Boots client controllers and routes server events to HUD/Camera/VFX |
| `src/client/CombatHUD.luau` | Bottom party status bar (HP/MP/SP), action buttons, turn prompt, converging square Addition reticle, floating damage/SP popups, Addition name & points readout |
| `src/client/InputController.luau` | Uses **Input Action System** (`InputContext` / `InputAction` / `InputBinding`) + `UserInputService.PreferredInput` for cross-platform timed-hit & menu prompts (KBM / Gamepad / Touch) |
| `src/client/CameraController.luau` | Smooth `TweenService` camera transitions: Wide Battle → Attack Close-Up → Enemy Focus → Victory Front Shot |
| `src/client/FeedbackController.luau` | Hit flashes, slash trails, micro screen shake, hitstop feel, target flinch, and 2D/3D **Audio API** (`AudioPlayer` + `Wire` + `AudioDeviceOutput` / `AudioEmitter`) |

---

## 4. Networking Contract (`ReplicatedStorage.Remotes`)

All payloads are validated on the server. The client **never** sends damage numbers, SP gains, or turn ownership.

| Name | Type | Direction | Payload | Server Validation |
|---|---|---|---|---|
| `RequestStartBattle` | `RemoteEvent` | C → S | `{ enemyId: string }` | Player not already in battle; valid `enemyId` in `UnitTemplates` |
| `RequestBattleAction` | `RemoteEvent` | C → S | `{ battleId: string, action: "Attack" \| "Guard" \| "Item" \| "Run", additionId: string?, targetId: string? }` | Player owns current turn; battle active; valid target & unlocked `additionId` |
| `SubmitAdditionHit` | `RemoteEvent` | C → S | `{ battleId: string, hitIndex: number }` | Battle in `AwaitingHit` state; `hitIndex == expectedHitIndex`; server compares `os.clock()` against expected window ± latency tolerance; max 1 submission per hitIndex |
| `BattleStateChanged` | `RemoteEvent` | S → C | `{ battleId: string, phase: "Intro" \| "PlayerTurn" \| "PlayerAttack" \| "EnemyTurn" \| "Victory" \| "Defeat", activeUnitId: string, units: {UnitSnapshot}, turnOrder: {string} }` | N/A (authoritative snapshot) |
| `AdditionStepEvent` | `RemoteEvent` | S → C | `{ battleId: string, additionId: string, hitIndex: number, totalHits: number, durationSec: number, windowSec: number }` | N/A (drives reticle animation) |
| `CombatFeedbackEvent` | `RemoteEvent` | S → C | `{ battleId: string, kind: "Hit" \| "Miss" \| "EnemyHit" \| "ComboEnd", targetId: string, damage: number, spGain: number, grade: "Perfect" \| "Good" \| "Miss"?, additionName: string?, points: number? }` | N/A (drives popups, flashes, audio, shake) |
| `GetBattleSnapshot` | `RemoteFunction` | C → S | `()` → `BattleSnapshot?` | Read-only current battle state (reconnect/sync safety) |

---

## 5. DataStore Schema *(Planned — Milestone 6)*
- **Store Name:** `PlayerRPGData_v1`
- **Key Format:** `User_{UserId}` (pass `{player.UserId}` as `userIds` in `SetAsync` / second return value of `UpdateAsync` for automated RTBF)
- **Schema:**
  ```lua
  {
      version = 1,
      level = 1,
      xp = 0,
      gold = 0,
      unlockedAdditions = { "DoubleSlash" },
      additionMastery = { DoubleSlash = 0 }, -- hit completion count
      equippedAddition = "DoubleSlash",
  }
  ```

---

## 6. Current Roblox Studio Setup Notes
- Active Studio place is local (`Place2`).
- For **Input Action System** (`InputContext`/`InputAction`), Studio requires `Workspace.PlayerScriptsUseInputActionSystem = Enabled` (manual property flip).
- For **Audio API** 3D emitters, `SoundService.DefaultListenerLocation` should be set to `Camera` (or `Character`).
- For **DataStore** testing (Milestone 6), publish place and enable *Studio Access to API Services*.

---

## 7. Milestone Roadmap
1. **Milestone 1 — 1v1 Dummy Battle Skeleton (No Timing Yet):**
   - Create `src/shared` (`CombatTypes`, `CombatConfig`, `UnitTemplates`, `Additions`, `Remotes`), minimal `src/server` (`init`, `CombatService`, `DamageCalculator`), minimal `src/client` (`init`, `CombatHUD`).
   - Start battle button → alternate Player basic attack & Dummy turn → HP updates → Win/Loss reset.
2. **Milestone 2 — Timed-Hit Addition Reticle (Core Fun Loop):**
   - Add `InputController` (`InputContext`/`InputAction` + `PreferredInput`).
   - Implement converging blue square reticle over center target box with server-validated `SubmitAdditionHit` window (`Double Slash` 2-hit + `Volcano` 3-hit).
   - Miss stops remaining hits; full combo grants bonus damage & SP.
3. **Milestone 3 — Dynamic Battle Camera & Combat Positioning:**
   - Add `CameraController`: Wide Battle view, Attack Close-Up angle, Enemy Focus, Victory front pose.
   - Smooth character lunge forward/return CFrame tweens.
4. **Milestone 4 — Combat "Juice" (VFX, Popups & Audio API):**
   - Add `FeedbackController`: solid white hit flash, slash trails, micro screen shake, enemy flinch, cascading `+SP` popups, floating damage numbers, Addition name + `points` summary, and `AudioPlayer`+`Wire` SFX.
5. **Milestone 5 — Skills, Selection Menu & Multi-Enemy Encounters:**
   - Addition selector (`Double Slash`, `Volcano`, `Burning Rush`, etc.), `Guard` command (with timed block option), `SP` gauge usage, multi-enemy targeting, and simple enemy AI behaviors.
6. **Milestone 6 — Progression, Rewards & Persistence:**
   - `DataService` with `pcall` + `User_{UserId}` keys, XP/level-ups, Addition mastery upgrades (completing an Addition X times boosts its multiplier/SP), gold, and victory rewards.
7. **Milestone 7 — World Exploration → Battle Transition:**
   - Overworld enemy triggers/touch zones smoothly transitioning into the battle arena and returning on victory/run.
