#!/bin/bash
# DFS (HQ 6603): put a new FusionBooks version live, or go back to 0.2.0. Run by Kyle only.
#
#   bash scripts/dfs-live/live.sh check            read which version is live
#   bash scripts/dfs-live/live.sh update <commit>  0.2.0 -> the tested commit (full 40 characters)
#   bash scripts/dfs-live/live.sh undo             the code back to 0.2.0 (then restore the database)
#
# Written for the one update from 0.2.0 (December 2026).
# Cloudflare's Rollback button can't undo this update (the new version adds a Durable Object), so
# "undo" deploys 0.2.0 plus an empty stand-in for it (undo-0.2.0.patch). Every run ends by reading
# the live site and saying which version is on: a deploy can report failure and still have worked.
set -u

ACCOUNT=c116fb7e055d9e33993ced0ceaeb3697
HEALTH=https://billing.digitalfusionstudios.com/api/health
OLD_COMMIT=fdc4684
OLD_VERSION=0.2.0
# DFS (HQ 8582): nothing older than this goes live.
MIN_VERSION=0.8.25
UNDO_COMMIT=undo684
BACKUPS=${DFS_BACKUPS:-/Volumes/Agent Work/backups/digital-fusion-studios}
TRIES=${DFS_LIVE_TRIES:-18}
WAIT=${DFS_LIVE_WAIT:-10}
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
ME="bash scripts/dfs-live/live.sh"
BUILD=""

cleanup() { [ -n "$BUILD" ] && rm -rf "$BUILD"; }
trap cleanup EXIT
trap 'echo; echo "STOPPED BY YOU. Next: $ME check"; exit 130' INT TERM

# Stops before anything was sent to Cloudflare.
stop() {
  echo
  echo "STOP: $1"
  echo "Nothing was changed by this run."
  if command -v curl >/dev/null 2>&1 && command -v node >/dev/null 2>&1; then
    read_live
    say_live
  fi
  echo "Next: ${2:-send Tim this screen.}"
  exit 1
}

# Sets STATE (old | undo | new | other | broken | unknown) and DETAIL from the live site.
read_live() {
  local out code body parsed
  STATE=unknown
  if ! out=$(curl -sS -m 30 -H 'Cache-Control: no-cache' -w '\n%{http_code}' "$HEALTH" 2>/dev/null); then
    DETAIL="no answer from the site"
    return
  fi
  code=${out##*$'\n'}
  body=${out%$'\n'*}
  parsed=$(printf '%s' "$body" | node -e '
    let s = ""; process.stdin.on("data", (d) => (s += d)).on("end", () => {
      try {
        const j = JSON.parse(s);
        const word = (v) => typeof v === "string" && /^[A-Za-z0-9._-]{1,40}$/.test(v);
        if (j && j.recovery === true) console.log("broken");
        else if (j && j.ok === true && word(j.version) && word(j.commit)) console.log("ok " + j.version + " " + j.commit);
        else console.log("bad");
      } catch { console.log("bad"); }
    })' 2>/dev/null)
  if [ "$parsed" = broken ]; then
    STATE=broken
    DETAIL="the app shows its recovery page"
    return
  fi
  if [ "$code" != 200 ] || [ "${parsed%% *}" != ok ]; then
    DETAIL="odd answer from the site (HTTP $code)"
    return
  fi
  local rest=${parsed#ok }
  local version=${rest%% *} commit=${rest##* }
  DETAIL="version $version, commit $commit"
  STATE=other
  [ "$version" = "$OLD_VERSION" ] && [ "$commit" = "$OLD_COMMIT" ] && STATE=old
  [ "$version" = "$OLD_VERSION" ] && [ "$commit" = "$UNDO_COMMIT" ] && STATE=undo
  [ -n "${NEW_COMMIT:-}" ] && [ "$version" = "$NEW_VERSION" ] && [ "$commit" = "$NEW_COMMIT" ] && STATE=new
}

say_live() {
  case $STATE in
    old) echo "LIVE NOW: the OLD version ($DETAIL)." ;;
    undo) echo "LIVE NOW: the OLD version, put back by undo ($DETAIL)." ;;
    new) echo "LIVE NOW: the NEW version ($DETAIL)." ;;
    other) echo "LIVE NOW: $DETAIL (not the old 0.2.0)." ;;
    broken) echo "LIVE NOW: BROKEN ($DETAIL)." ;;
    *) echo "LIVE NOW: CANNOT TELL ($DETAIL)." ;;
  esac
}

# The one next step after "check". A broken, silent or unexpected app is not success (exit 1).
check_next() {
  case $STATE in
    old) echo "Next: nothing is updated. Run the update line (step 6) on your page again, or ask Tim." ;;
    undo) echo "Next: restore the database (\"undo\" on your page). Already restored? Then do nothing." ;;
    broken)
      echo "Next: $ME undo"
      exit 1
      ;;
    other)
      case $DETAIL in
        "version $OLD_VERSION,"*)
          echo "Next: send Tim this screen."
          exit 1
          ;;
      esac
      echo "Next: just updated? Do the checks on your page (step 7). Anything else: send Tim this screen."
      ;;
    *)
      echo "Next: wait 2 minutes, run this check again, and send Tim the screen."
      exit 1
      ;;
  esac
}

# Reads live until it shows $1 (or breaks), because a new version takes a little while to arrive.
wait_for() {
  local i=0
  while :; do
    read_live
    [ "$STATE" = "$1" ] && return
    [ "$STATE" = broken ] && return
    i=$((i + 1))
    [ "$i" -ge "$TRIES" ] && return
    echo "  waiting... ($DETAIL)"
    sleep "$WAIT"
  done
}

need_tools() {
  local tool
  for tool in git node pnpm curl; do
    command -v "$tool" >/dev/null 2>&1 || stop "'$tool' was not found on this Mac."
  done
}

# build <commit> <label shown by the app> [patch]: a clean copy of that commit, then a dry run.
build() {
  BUILD=$(mktemp -d "${TMPDIR:-/tmp}/fusionbooks-live.XXXXXX") || stop "no temporary folder."
  echo "Building (a few minutes, nothing is sent yet)..."
  git -C "$REPO" archive --format=tar "$1" | tar -xf - -C "$BUILD" || stop "could not copy the code."
  [ -f "$BUILD/package.json" ] || stop "the copy of the code is empty."
  if [ -n "${3:-}" ]; then
    (cd "$BUILD" && git apply "$3") || stop "the undo patch did not fit."
  fi
  export CLOUDFLARE_ACCOUNT_ID=$ACCOUNT WORKERS_CI_COMMIT_SHA=$2 FRESHBOS_REPOSITORY=iamcanadian1973/freshbos
  (cd "$BUILD" && pnpm install --frozen-lockfile >install.log 2>&1) || {
    tail -15 "$BUILD/install.log"
    stop "installing failed."
  }
  (cd "$BUILD" && pnpm exec cf deploy --dry-run >dry-run.log 2>&1) || {
    tail -15 "$BUILD/dry-run.log"
    stop "the build check failed."
  }
  echo "Build check passed."
  # We use one address (HQ 8582). This script's copy is used, because 0.2.0 has none.
  (cd "$BUILD" && node "$HERE/check-address.mjs") || stop "the address check failed."
}

# ask <word>: only that exact word goes on.
ask() {
  local answer=""
  printf 'Type %s and press Return to go on. Anything else stops: ' "$1"
  read -r answer || answer=""
  [ "$answer" = "$1" ] || stop "you did not type $1."
}

deploy() {
  echo "Putting it live..."
  (cd "$BUILD" && pnpm run deploy)
  DEPLOY=$?
  [ "$DEPLOY" = 0 ] || echo "The deploy tool reported a problem. Checking what is really live..."
}

update() {
  local sha=$1
  need_tools
  printf '%s' "$sha" | grep -qE '^[0-9a-f]{40}$' || stop "give the full 40-character commit after 'update'."
  git -C "$REPO" fetch --quiet origin main || stop "could not reach GitHub."
  git -C "$REPO" merge-base --is-ancestor "$sha" origin/main 2>/dev/null || stop "that commit is not on main."
  git -C "$REPO" show "$sha:src/db/merge-uncategorized.ts" 2>/dev/null | grep -qF "NOT LIKE '_cf_%'" ||
    stop "that commit does not have the crash fix (HQ 6603), so the update would break."
  # Tim: the update waits for the PayPal test-to-live fix. Its merge is known by the title GitHub gives it.
  git -C "$REPO" log --format=%s "$sha" |
    grep -qE '\(HQ 6656\) \(#[0-9]+\)$|^Merge pull request #[0-9]+ from [^ ]+/hq/task-6656$' ||
    stop "that commit does not have the PayPal fix (HQ 6656). The update waits for it."
  NEW_COMMIT=$(printf '%.7s' "$sha")
  NEW_VERSION=$(git -C "$REPO" show "$sha:package.json" | node -p 'JSON.parse(require("fs").readFileSync(0)).version') ||
    stop "could not read the version of that commit."
  # Numbers, not letters: 0.8.9 is older than 0.8.25, and 0.10.0 is newer.
  node -e '
    const [made, min] = process.argv.slice(1).map((v) => v.split(".").map(Number));
    if (!/^\d+\.\d+\.\d+$/.test(process.argv[1])) process.exit(1);
    const i = made.findIndex((n, k) => n !== min[k]);
    process.exit(i < 0 || made[i] > min[i] ? 0 : 1);
  ' -- "$NEW_VERSION" "$MIN_VERSION" ||
    stop "that commit is version '$NEW_VERSION'. Only $MIN_VERSION or newer can go live." \
      "use the line on your newest page, or send Tim this screen."
  read_live
  if [ "$STATE" = new ]; then
    say_live
    echo "Already done. Next: the checks on your page."
    exit 0
  fi
  [ "$STATE" = old ] || [ "$STATE" = undo ] || stop "the live site is not on 0.2.0, so this update does not apply."
  # backup.sh writes "finished" last, so a half-made backup does not count.
  local backup
  backup=$(find "$BACKUPS" -mindepth 2 -maxdepth 2 -path '*-fusionbooks-before-update/finished' \
    -mmin -720 2>/dev/null | sort | tail -1)
  backup=${backup%/finished}
  [ -n "$backup" ] || stop "there is no finished backup from the last 12 hours in $BACKUPS." \
    "do the backup (step 5 on your page), then run this line again."
  say_live
  build "$sha" "$sha"
  echo
  echo "Before you go on, all three must be true:"
  echo "  1. This finished backup is the one you just made:"
  echo "     $backup"
  echo "  2. Settings > Basic Information > Business Time Zone shows America/Vancouver."
  echo "  3. Settings > Email says 'Not configured' beside Outgoing Email."
  ask UPDATE
  deploy
  wait_for new
  echo
  say_live
  case $STATE in
    new)
      echo "DONE. Next: the checks on your page."
      exit 0
      ;;
    broken) echo "Next: $ME undo" ;;
    old | undo)
      echo "The update is not showing: the old version still answers."
      echo "Next: wait 2 minutes, then run: $ME check   (and send Tim the screen)"
      ;;
    *) echo "Next: wait 2 minutes, then run: $ME check   (and send Tim the screen)" ;;
  esac
  exit 1
}

undo() {
  need_tools
  git -C "$REPO" cat-file -e "$OLD_COMMIT^{commit}" 2>/dev/null || stop "the old code ($OLD_COMMIT) is not in this folder."
  read_live
  if [ "$STATE" = old ]; then
    say_live
    echo "Nothing to undo."
    exit 0
  fi
  say_live
  if [ "$STATE" = undo ]; then
    restore_next
    exit 0
  fi
  build "$OLD_COMMIT" "$UNDO_COMMIT" "$HERE/undo-0.2.0.patch"
  echo
  echo "This puts the old 0.2.0 app back. After it, you restore the database in Settings."
  ask UNDO
  deploy
  wait_for undo
  echo
  say_live
  if [ "$STATE" = undo ]; then
    restore_next
    exit 0
  fi
  echo "The undo is not showing. Next: wait 2 minutes, then run: $ME check   (and send Tim the screen)"
  exit 1
}

restore_next() {
  echo "Next: sign in > Settings > Backups > Restore points >"
  echo "      'Before an update (database version 17 -> ...)' dated the day of the update > Restore."
  echo "      This removes anything typed in since the update. If there is something to keep, ask Tim first."
  echo "Then: do not change passwords or users until we update again."
}

case ${1:-} in
  check)
    need_tools
    read_live
    say_live
    check_next
    ;;
  update) update "${2:-}" ;;
  undo) undo ;;
  *)
    echo "Use: $ME check | update <commit> | undo"
    exit 2
    ;;
esac
