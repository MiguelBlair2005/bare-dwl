#!/bin/bash
# Snapshot the entire ~/Documents folder to GitHub (MiguelBlair2005/documents).
# Nested repos' .git dirs are moved aside so their contents are tracked,
# then restored even when the run fails.
set -Eeuo pipefail

DOCS="$HOME/Documents"
LOG="$HOME/.local/share/cloud-sync.log"
LOCK="$HOME/.local/state/docs-push.lock"
NEST_ROOT="$HOME/.local/state/docs-push-nested"
export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"

mkdir -p "$(dirname "$LOG")" "$HOME/.local/state"
exec 9>"$LOCK"
if ! flock -n 9; then
  echo "another docs-push is running" >&2
  exit 0
fi

log() { printf '%s %s\n' "$(date '+%F %H:%M:%S')" "$*" >> "$LOG"; }
notify() {
  command -v dunstify >/dev/null 2>&1 || return 0
  dunstify -u "$1" "$2" "$3" 2>/dev/null || true
}
fail() { log "DOCS FAIL $*"; notify critical "Documents backup failed" "$*"; exit 1; }

rotate_log() {
  if [ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt 1048576 ]; then
    tail -n 800 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
  fi
}

wait_for_network() {
  for attempt in 1 2 3 4 5 6; do
    if timeout 15 git ls-remote https://github.com/MiguelBlair2005/documents.git HEAD >/dev/null 2>&1; then
      return 0
    fi
    [ "$attempt" -lt 6 ] && sleep $((attempt * 15))
  done
  return 1
}

push_with_retry() {
  local branch
  branch="$(git -C "$DOCS" branch --show-current)"
  for attempt in 1 2 3; do
    if timeout 240 git -C "$DOCS" push origin "$branch"; then
      log "documents: pushed"
      return 0
    fi
    log "documents: push attempt $attempt failed"
    [ "$attempt" -lt 3 ] && sleep $((attempt * 30))
  done
  log "documents: push deferred to next run"
  notify normal "Documents backup deferred" "Could not reach GitHub. Will retry next run."
  return 1
}

[ -d "$DOCS/.git" ] || fail "documents repo missing at $DOCS"
rotate_log
log "== docs run start =="

# Integrate remote first, while nested .git dirs are still where they belong.
if wait_for_network; then
  branch="$(git -C "$DOCS" branch --show-current)"
  timeout 120 git -C "$DOCS" fetch origin "$branch" || fail "fetch failed"
  if ! git -C "$DOCS" merge --ff-only "origin/$branch" >/dev/null 2>&1; then
    git -C "$DOCS" merge --abort >/dev/null 2>&1 || true
    git -C "$DOCS" rebase "origin/$branch" >/dev/null 2>&1 \
      || { git -C "$DOCS" rebase --abort >/dev/null 2>&1 || true; fail "local and remote commits conflict; resolve manually in $DOCS"; }
  fi
else
  log "documents: offline, snapshotting locally only"
fi

# Move nested .git dirs aside so their contents are tracked as plain files.
NEST_DIR="$(mktemp -d "$NEST_ROOT.XXXXXX")"
NESTED=()
while IFS= read -r -d '' gitdir; do
  NESTED+=("${gitdir%/.git}")
done < <(find "$DOCS" -mindepth 2 -maxdepth 3 -name .git -type d -print0 2>/dev/null)

restore_nested() {
  local i=0 d
  for d in "${NESTED[@]}"; do
    if [ -d "$NEST_DIR/$i/.git" ]; then
      mkdir -p "$d"
      mv "$NEST_DIR/$i/.git" "$d/.git"
    fi
    i=$((i+1))
  done
  rmdir "$NEST_DIR" 2>/dev/null || true
}
trap restore_nested EXIT

i=0
for d in "${NESTED[@]}"; do
  mkdir -p "$NEST_DIR/$i"
  mv "$d/.git" "$NEST_DIR/$i/.git"
  i=$((i+1))
done

git -C "$DOCS" add -A
if git -C "$DOCS" diff --cached --quiet; then
  branch_now="$(git -C "$DOCS" branch --show-current)"
  ahead=$(git -C "$DOCS" rev-list --count "origin/$branch_now..HEAD" 2>/dev/null || echo 0)
  if [ "$ahead" -gt 0 ]; then
    log "documents: no changes, pushing $ahead stranded commit(s)"
    push_with_retry || { log "documents: stranded push failed"; exit 1; }
  else
    log "documents: no changes"
    echo "nothing changed"
  fi
  exit 0
fi

git -C "$DOCS" commit -qm "Documents snapshot $(date '+%F %H:%M')"
log "documents: committed snapshot"
restore_nested
trap - EXIT

if wait_for_network; then
  push_with_retry || { log "== docs run end FAILED =="; exit 1; }
else
  log "documents: push deferred (offline)"
  notify normal "Documents backup deferred" "Offline. Snapshot committed locally; push will retry next run."
fi

log "== docs run end =="
notify low "Documents backup" "Snapshot committed and pushed to GitHub."
