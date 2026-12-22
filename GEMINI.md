# Project Rules: Roblox Game (Rojo + Obsidian Memory)

## 1. Scope & Stack
- This workspace is a **Roblox game** synced via **Rojo**.
- All Roblox code lives strictly inside `src/`:
  - `src/client/` -> Client scripts (`LocalScript`, UI, input, visual effects)
  - `src/server/` -> Server scripts (`Script`, DataStore, leaderstats, RemoteEvent validation)
  - `src/shared/` -> Shared modules (`ModuleScript`, constants, configs, helpers)
- **Never** put notes, logs, or Markdown files inside `src/` so Rojo does not sync them to Roblox Studio.
- Do **not** modify `default.project.json` unless explicitly asked.

## 2. Token-Saving Memory Workflow (`ai-memory/`)
- Use the `ai-memory/` folder (open in Obsidian) as the source of truth instead of relying on long chat history.
- **Before starting a task (especially in a new chat):**
  1. Read `ai-memory/ARCHITECTURE.md`.
  2. Read the **latest entries** of `ai-memory/SESSION_LOG.md` (and `ai-memory/BUGS_AND_TODO.md` if it exists).
- **After completing every task or file edit:**
  - Append a short bullet entry to `ai-memory/SESSION_LOG.md` using this format:
    ```markdown
    ### [YYYY-MM-DD] Task Title
    - **Prompt:** 1-sentence summary of what was requested.
    - **Changes:** Exact file paths created or modified.
    - **Decisions/Notes:** Important names (RemoteEvents, DataStore keys, leaderstats fields, constants).
    - **Open Issues / Next:** Anything broken or left to do.
    ```
  - Update `ai-memory/ARCHITECTURE.md` only when adding a new major system, folder, RemoteEvent, or DataStore schema.
  - Keep logs brief and token-efficient. **Never** paste full code blocks into `SESSION_LOG.md`.
- **Log compaction:** If `ai-memory/SESSION_LOG.md` exceeds ~150 lines, summarize older entries into `ARCHITECTURE.md` and note that older logs can be archived.

## 3. Luau & Roblox Best Practices
- Use modern **Luau** conventions and `--!strict` where practical.
- Always use `task.wait()`, `task.spawn()`, `task.delay()`, and `task.defer()`—never use deprecated `wait()`, `spawn()`, or `delay()`.
- Wrap all **DataStoreService** calls (`GetAsync`, `SetAsync`, `UpdateAsync`) inside `pcall` and handle errors safely.
- **Server authority:** Validate all client requests on the server (currency, purchases, rewards, skips). Never trust values sent directly from the client.
- Keep scripts modular and avoid putting all logic in a single huge script.
- When creating `RemoteEvent` or `RemoteFunction` references, document their exact names and paths in `ai-memory/ARCHITECTURE.md`.

## 4. Communication Style
- Be concise and direct. Explain only what changed and how to test it in Roblox Studio.
- If a change requires manual setup in Roblox Studio (e.g., creating a Part, UI button, Sound, or enabling Studio Access to API Services), list the exact steps briefly at the end.