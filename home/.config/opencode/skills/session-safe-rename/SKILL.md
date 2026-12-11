---
name: session-safe-rename
description: Use when renaming or moving any folder that may hold an OpenCode session or T3 Code project. Re-points stored paths so sessions keep working.
---

# Session-safe rename

A session stores its workspace path. A bare `mv` breaks it. Move the folder, re-point every path store, then verify. Never delete sessions to fix a rename.

## 1. Inventory

Read before moving. Find affected rows in:

- OpenCode: `session_v2.directory`, `session.path`, `project.worktree` in `~/.local/share/opencode/opencode.db`
- T3 Code: `projection_projects.workspace_root` in `~/.t3/userdata/statev2.sqlite discoverable via $T3CODE_HOME`

Use exact matches or `old + "/%"`, never `%old%`.

Show the inventory and confirm with the user if more than one session or project is affected.

## 2. Back up

Copy `opencode.db` (+ `-wal`/`-shm`) and `statev2.sqlite` (+ siblings) to a scratch dir. Keep until verification passes.

## 3. Move

`mv`, or `git mv` for a tracked repo. For a git worktree, run `git worktree repair <new path>` from the parent repo.

## 4. Re-point

Do **T3 first**. T3 tools can disappear after `session_move`.

- `t3_project_update({ projectId, workspaceRoot: newPath })` for every T3 project.
- `session_move({ sessionID, directory: newPath })` for every session. Omit `sessionID` only for the current session. Do not run destination-dependent tools in the same call.
- Rebind any worktree paths.

If T3 tools are absent, patch by id after backing up:

```sh
python3 - <<'EOF'
import sqlite3, os, datetime
p = (os.environ.get("T3CODE_HOME") or os.path.expanduser("~/.t3")) + "/userdata/statev2.sqlite"
db = sqlite3.connect(p)
now = datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z")
db.execute("update projection_projects set workspace_root=?, updated_at=? where project_id=?", (NEW, now, PID))
db.commit(); db.close()
EOF
```

## 5. Verify

- Old rows are gone; moved rows now equal the new path in both DBs.
- `t3_project_list` shows the new root; a thread there starts without "workspace folder no longer exists".
- `test -d NEW` and `test ! -e OLD`.

Stop if verification fails.

## 6. Fix stale references

Grep for the old path in configs, scripts, symlinks, autostart, AGENTS.md, dotfiles, and fix them.

## Recovery

If a thread says its workspace folder is missing, find the renamed folder first. Check all three path stores, re-point them, then send a fresh-context turn to the failed thread.

## Never

No bare `mv`. No deleting sessions to fix a rename. No raw DB edits without a backup. No hardcoded namespace or home. No `like %old%` for paths.
