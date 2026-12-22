#!/bin/bash
# DFS (HQ 6603): keep the database file Kyle just downloaded, save the uploaded files beside it,
# and prove the backup reads back. Run by Kyle only. Reads the live file storage; changes nothing.
#
#   1. In the app: Settings > Backups > Download a backup.
#   2. bash scripts/dfs-live/backup.sh
set -u
umask 077

ACCOUNT=c116fb7e055d9e33993ced0ceaeb3697
BUCKET=freshbos-billing
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
FROM=${DFS_DOWNLOADS:-$HOME/Downloads}
ROOT=${DFS_BACKUPS:-/Volumes/Agent Work/backups/digital-fusion-studios}

stop() {
  echo
  echo "STOP: $1"
  echo "There is NO finished backup. Do not update. Next: send Tim this screen."
  echo "Also delete any freshbos-backup file left in $FROM: it has your scrambled passwords in it."
  exit 1
}

for tool in sqlite3 pnpm shasum; do
  command -v "$tool" >/dev/null 2>&1 || stop "'$tool' was not found on this Mac."
done
[ -d "$(dirname "$(dirname "$ROOT")")" ] || stop "the Agent Work drive is not there."

# The newest download from the last hour: an older file is an older copy of the books.
FILE=$(find "$FROM" -maxdepth 1 -name 'freshbos-backup-*.sql' -mmin -60 -print0 2>/dev/null |
  xargs -0 ls -t 2>/dev/null | head -1)
case $FILE in
  *.sql) ;;
  *) stop "no backup downloaded in the last hour in $FROM." ;;
esac

DEST="$ROOT/$(date +%Y-%m-%d_%H%M)-fusionbooks-before-update"
mkdir -p "$DEST/files" || stop "could not make the backup folder."
chmod 700 "$DEST"
rm -f "$DEST/finished" # a second run in the same minute uses this folder again
cp "$FILE" "$DEST/database.sql" || stop "could not copy the backup file."
cmp -s "$FILE" "$DEST/database.sql" || stop "the copy differs from the download."

# Read it back: load every line into a blank copy of the 0.2.0 database, stopping at any error.
load() {
  printf '.bail on\n.read "%s"\n.read "%s"\n%s\n' "$HERE/schema-0.2.0.sql" "$DEST/database.sql" "$1" |
    sqlite3 -batch -separator '	' :memory:
}
COUNTS=$(load "select (select count(*) from clients), (select count(*) from invoices),
  (select count(*) from payments), (select count(*) from expenses), (select count(*) from users);") ||
  stop "the backup file does not load (damaged or cut off)."
IFS='	' read -r CLIENTS INVOICES PAYMENTS EXPENSES USERS <<EOF
$COUNTS
EOF
[ "${USERS:-0}" -gt 0 ] 2>/dev/null || stop "the backup has no users in it, so it is not complete."

# The uploaded files (receipts, logos) live outside the database. Files the database keeps itself
# are already inside database.sql.
LIST=$(load "select local_path, coalesce(sha256, '') from files
  where coalesce(local_path, '') <> '' and local_path not in (select key from file_blobs);") ||
  stop "could not list the uploaded files."
TOTAL=0
if [ -n "$LIST" ]; then
  [ -d "$REPO/node_modules" ] || (cd "$REPO" && pnpm install --frozen-lockfile >/dev/null) || stop "installing failed."
  export CLOUDFLARE_ACCOUNT_ID=$ACCOUNT
  while IFS='	' read -r key sum; do
    case $key in
      /* | *..*) stop "a file has an unsafe name: $key" ;;
    esac
    mkdir -p "$DEST/files/$(dirname "$key")"
    (cd "$REPO" && pnpm --silent exec cf r2 objects get "$key" --bucket-name "$BUCKET" </dev/null) >"$DEST/files/$key" ||
      stop "could not download the file $key (are you signed in? pnpm exec cf auth login)."
    if [ -n "$sum" ]; then
      [ "$(shasum -a 256 "$DEST/files/$key" | cut -d' ' -f1)" = "$sum" ] || stop "the file $key came down damaged."
    fi
    TOTAL=$((TOTAL + 1))
  done <<EOF
$LIST
EOF
fi

# It holds password hashes: leave no copy in Downloads.
rm -f "$FILE"
# Last of all: live.sh will not update without this file.
: >"$DEST/finished" || stop "could not mark the backup finished."
echo
echo "BACKUP OK"
echo "  Folder:   $DEST"
echo "  Clients:  $CLIENTS"
echo "  Invoices: $INVOICES"
echo "  Payments: $PAYMENTS"
echo "  Expenses: $EXPENSES"
echo "  Uploaded files: $TOTAL"
echo "Next: check the Clients and Invoices numbers match the app. If they do, go on."
