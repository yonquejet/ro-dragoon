# Session Log

### [2026-12-22] RPG Battle System Planning & Reference Breakdown
- **Prompt:** Analyze attached *Legend of Dragoon* (Dart's Additions) video reference, design a modular Rojo RPG battle architecture in `ai-memory/ARCHITECTURE.md`, define a milestone roadmap, and wait for approval before coding.
- **Changes:** Updated `ai-memory/ARCHITECTURE.md` with reference breakdown, modular `src/` layout, exact `ReplicatedStorage.Remotes` contract, planned `DataStore` schema, Studio setup notes, and 7-milestone roadmap.
- **Decisions/Notes:** Hybrid turn-based + timed-hit QTE ("Addition") system; server-authoritative combat state & hit-window timestamps; modern Roblox APIs (`InputContext`/`InputAction`, `PreferredInput`, Audio API `AudioPlayer`+`Wire`, `User_{UserId}` DataStore keys). No scripts created in `src/` yet.
- **Open Issues / Next:** Awaiting user approval to begin Milestone 1 (1v1 dummy battle skeleton). Note: confirm whether global git/deploy rule applies to this Rojo project.

### [2026-12-22] Milestone 1 — 1v1 Dummy Battle Skeleton (PC Spacebar)
- **Prompt:** Use PC keyboard `Space` first (mobile touch later) and build Milestone 1.
- **Changes:** Created `src/shared/CombatTypes.luau`, `src/shared/CombatConfig.luau`, `src/shared/Remotes.luau`, `src/shared/UnitTemplates.luau`, `src/shared/Additions.luau`, `src/server/DamageCalculator.luau`, `src/server/CombatService.luau`, `src/client/InputController.luau`, `src/client/CombatHUD.luau`; updated `src/server/init.server.luau` and `src/client/init.client.luau`.
- **Decisions/Notes:** Used Roblox Input Action System (`ReplicatedStorage.Inputs.CombatContext`, `Priority = 2000`, `Sink` toggled during active battle, `CombatConfirm` bound to `Enum.KeyCode.Space`, helper `bindTouchButton` ready for M2). Fixed `GetStringForKeyCode(Space)` returning `" "` by checking `match("%S")` and falling back to `"SPACE"`. Remotes match `ARCHITECTURE.md`. Verified full 4-turn battle → Victory → Rematch reset in Studio playtest with zero errors.
- **Open Issues / Next:** Manual Studio step recommended: set `Workspace.PlayerScriptsUseInputActionSystem = Enabled` so `CombatContext.Sink` blocks default jump during battle. Ready for Milestone 2 (timed-hit converging blue square Addition reticle).
