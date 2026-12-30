---
title: "Plan and scripts to update the live app from 0.2.0"
type: feature
created: 2026-12-21
status: review
baseline_revision: 76d8db44
risk: high
---

## Intent

Kyle can update billing.digitalfusionstudios.com (Worker `freshbos-billing`) from 0.2.0 (`fdc4684`) to `main` with 0.8.25 (HQ 8582) in a few lines, undo it, and see at every stop which version is live. HQ 6603. Nothing live is changed by this work.

## Acceptance

- AC-6603-1: the update and the undo both ran on a made-up copy, with saved evidence.
- AC-6603-2: Kyle's lines are exact and stop safely on any error (`src/server/dfs-live-scripts.test.ts`).
- AC-6603-3: nothing live was touched. The only live contact was reading `/api/health`.

## Decisions

- **The update as merged would have broken the live app.** Database update 44 (merge the two "Uncategorized" categories) read Cloudflare's own `_cf_METADATA` table. A Durable Object refuses that (`SQLITE_AUTH`), so books with both categories would stop at the recovery page. Node tests cannot see it; the practice run in workerd did. Fixed in `src/db/merge-uncategorized.ts` with a test. Upstream has the same fault.
- **Cloudflare's Rollback cannot undo this update**: the new version adds the Durable Object `FreshbosDirectoryDO`, and a rollback cannot cross that change. Undo deploys 0.2.0 plus an empty class of that name (`scripts/dfs-live/undo-0.2.0.patch`), which keeps its data, and then restores the database from the restore point the update saved.
- **The live site is the judge.** `live.sh` reads `/api/health` before and after, whatever the deploy tool reports.

## The plan

**Waits for:** the join of 0.8.25 (HQ 8582) merged into `main`. `live.sh update` refuses anything older than 0.8.25, a commit without the PayPal fix (HQ 6656) or without the crash fix, and a build that would open a second address (we use one address).

**One value to fill in: `<COMMIT>`** (step 6), the full commit of `main` after that merge. Whoever fills it in first runs `git diff <tested commit> <COMMIT>`, where the tested commit is the one HQ 8582 handed in. It must be empty; if not, the practice run is rerun before Kyle gets the lines.

Build time is a few minutes with the old app still serving; the database changes run on the first request (0.3 s on 5,000 invoices and 13,500 expenses, measured for 0.8.18). Allow 20 minutes, at a time nobody is typing into the app.

Folder for every line: `~/Projects/freshbos`

| Step | Do                                                                                                                       | See                                                | Stop if                               |
| ---- | ------------------------------------------------------------------------------------------------------------------------ | -------------------------------------------------- | ------------------------------------- |
| 1    | `git pull --ff-only && pnpm install --frozen-lockfile && pnpm exec cf auth login`                                        | the browser says signed in                         | any error                             |
| 2    | App: Settings, Basic Information, Business Time Zone. Press Save Changes                                                 | `America/Vancouver` (pick it if not, then Save)    | it will not save                      |
| 3    | App: Settings, Email Customization                                                                                       | Outgoing Email says `Not configured`               | a server is filled in                 |
| 4    | App: write down the number of clients and invoices, the Accounts Aging total, and the recurring list with its next dates |                                                    |                                       |
| 5    | App: Settings, Backups, Download a backup. Then `bash scripts/dfs-live/backup.sh`                                        | `BACKUP OK` and the same client and invoice counts | anything else                         |
| 6    | `bash scripts/dfs-live/live.sh update <COMMIT>` and type `UPDATE`                                                        | `LIVE NOW: the NEW version` and `DONE`             | anything else: follow its `Next` line |

`backup.sh` writes a `finished` file last; step 6 refuses without one from the last 12 hours and names the folder it found. `live.sh check` ends with one `Next` line, and exits 1 when the app is broken, silent or unexpected. During step 6 or an undo, `cf` may ask “Would you like to continue?”: type `y`, unless the lines above it say secrets will be replaced.

Undo: `bash scripts/dfs-live/live.sh undo`, type `UNDO`, then Settings, Backups, Restore points, "Before an update (database version 17 → 65)", Restore.

### After the update (look only)

1. Sign in with password and 2-step code.
2. Clients, invoices and the Accounts Aging total match step 4.
3. The recurring list shows the same profiles, the same send or draft or paused choice and the same next dates.
4. Settings, Email Customization: Outgoing Email still says `Not configured`. Settings, Single Sign-On: off.

### Changes that are expected

- Two "Uncategorized" expense categories become one.
- A payment made through the API with a gateway name but no real charge becomes a normal payment, with a note.
- Stored invite and reset emails lose their sign-in links.
- Old Tips and Card Rounding income now names its client.
- Imported team members who never signed in show as not invited, and an imported owner who never signed in becomes an admin.
- Payments Collected and Revenue by Client now count other income (and credit notes in revenue). Tax Summary has new columns and no longer counts a two-tax invoice's base twice. Trial Balance renames "Expenses (6000)" to "Operating Expenses (6000)".

### Jobs, email, settings

- There is no five-minute or daily cron job, on either version: one Durable Object alarm wakes when work is due. The new version adds a once-a-day check that tells owners and admins (never clients) about invoices that became overdue in the last 3 days, or sent emails not opened after 7 to 14 days.
- With no email set up (live today), the first run sends nothing, and turning email on afterwards sends no backlog. With email set up, the practice first run sent exactly one message, to the owner.
- Before turning email on, look at Team Members: owner and admin notices (for example late invoices) also go to an imported admin who was never invited. No client gets them.
- No new secret or setting is required. Optional and unset: `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `STRIPE_PUBLISHABLE_KEY`, `BACKUP_TOKEN`, `SENTRY_DSN`, `UPDATE_CHECK`. Single sign-on stays off.

### What cannot be undone

- Anything typed in after the update is lost by restoring the database.
- Passwords, 2-step, users and API keys changed between an undo and the next update are forgotten by that update: the old ones work again. (Tested.)
- The restore point lasts 30 days. After that only the backup file is left.
- Cloudflare's own Rollback button stays unusable for this change.
- Emails already sent stay sent (none while email is off).

## Practice run

For 0.8.25 (HQ 8582, 29 Dec 2026), made-up books in the 0.2.0 build (workerd, this Mac): 8 clients, 20 invoices, 3 estimates, 9 payments, 54 expenses, 5 recurring profiles, two-step sign-in, a tip and a rounding income with no client, two imported members who never signed in, and two "Uncategorized" categories.

- Books database 17 to 65, sign-in data 11. Clients, invoices, estimates, repeat choices and next dates unchanged. Only the expected changes above.
- Old signed-in session, API token and password with 2-step work; a wrong password is refused.
- Email off: no mail. A mail catcher on: no mail to any client; the owner and the imported admin got the notices named above.
- `backup.sh` made a whole backup and refused a cut-off file. `live.sh update` and `undo` ran with stand-ins.
- Undo build on the updated data starts and signs in. Database put back: every listed record and report equals the first state. Updating again works.

The first practice run, for 0.8.18, is in HQ evidence folder `6603`; this one is in HQ task 8582's evidence.

## Not proven here

Only a real Cloudflare deploy can show these: that Cloudflare accepts the undo deploy; that the Restore button really restores (local workerd cannot do it, so the practice swapped the database file); the time limit during the database changes; that `--durable-objects-code-update-mode immediate` switches the database at once; that our address stays attached with the two other addresses off (`cf` may print "No targets deployed"); and that files come down from the real file store. A throwaway Worker with made-up data would show all three.

## Review notes

- `live.sh` runs under `bash`, so the shell's Safe Chain wrapper around `pnpm` does not apply to its frozen-lockfile install.
- `scripts/dfs-live/schema-0.2.0.sql` is the table layout of 0.2.0, taken from the practice database. It holds no data.
